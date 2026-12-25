/* V2 (25 Dec 2026): how many dots does the game paint? Godot cannot say, so this small helper stands between it and the drawing program (a Vulkan layer).
   For every pass of every frame it writes one line into the file $DOTS:  P width height colours samples format DOTS triangles milliseconds
   (F n = a new frame; format 124 = the sun's shadows, 130 = the first pass, 97 = the colours, 44 = the window). A test tool only, never part of the game.
   build.sh makes it and says how to switch it on. One device, one queue, one thread that records: enough for Godot. */
#include <vulkan/vulkan.h>
#include <vulkan/vk_layer.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#define EXPORT __attribute__((visibility("default")))
#define MAXQ 1024
static PFN_vkGetInstanceProcAddr gipa; static PFN_vkGetDeviceProcAddr gdpa; static VkInstance inst; static VkDevice dev;
static PFN_vkCmdBeginRenderPass BeginRP; static PFN_vkCmdEndRenderPass EndRP; static PFN_vkQueuePresentKHR Present; static PFN_vkCreateRenderPass CRP; static PFN_vkCreateRenderPass2KHR CRP2;
static PFN_vkCmdResetQueryPool Reset; static PFN_vkCmdBeginQuery BeginQ; static PFN_vkCmdEndQuery EndQ; static PFN_vkCmdWriteTimestamp Stamp; static PFN_vkGetQueryPoolResults Get; static PFN_vkDeviceWaitIdle Idle; static PFN_vkCreateQueryPool CQP;
static VkQueryPool pool, tpool; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static struct { uint32_t w, h, col, smp, fmt; } seen[MAXQ]; static uint32_t used; static long frame; static FILE *out;
static struct { VkRenderPass rp; uint32_t col, smp, fmt; } rps[8192]; static uint32_t nrp;
static __thread uint32_t cur; static __thread int in;

static VKAPI_ATTR void VKAPI_CALL my_BeginRP(VkCommandBuffer cb, const VkRenderPassBeginInfo *b, VkSubpassContents c) {
	pthread_mutex_lock(&mu); uint32_t q = used < MAXQ ? used++ : MAXQ; 
	if (q < MAXQ) { seen[q].w = b->renderArea.extent.width; seen[q].h = b->renderArea.extent.height; seen[q].col = 99;
		for (uint32_t i = 0; i < nrp; i++) if (rps[i].rp == b->renderPass) { seen[q].col = rps[i].col; seen[q].smp = rps[i].smp; seen[q].fmt = rps[i].fmt; } }
	pthread_mutex_unlock(&mu);
	in = 0;
	if (q < MAXQ && pool && c == VK_SUBPASS_CONTENTS_INLINE) { cur = q; in = 1; Reset(cb, pool, q, 1); Reset(cb, tpool, 2 * q, 2); Stamp(cb, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, tpool, 2 * q); BeginQ(cb, pool, q, 0); }
	else if (q < MAXQ) seen[q].col = 1000;
	BeginRP(cb, b, c);
}
static VKAPI_ATTR void VKAPI_CALL my_EndRP(VkCommandBuffer cb) {
	EndRP(cb);
	if (in) { EndQ(cb, pool, cur); Stamp(cb, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, tpool, 2 * cur + 1); in = 0; }
}
static VKAPI_ATTR VkResult VKAPI_CALL my_Present(VkQueue q, const VkPresentInfoKHR *p) {
	pthread_mutex_lock(&mu);
	if (!out) { const char *f = getenv("DOTS"); out = fopen(f ? f : "/tmp/dots.csv", "w"); }
	Idle(dev);
	fprintf(out, "F %ld\n", frame++);
	for (uint32_t i = 0; i < used; i++) { if (seen[i].col == 1000) { fprintf(out, "P %u %u ? ? 0 0 0 0\n", seen[i].w, seen[i].h); continue; }
		uint64_t s[3] = { 0 }, t[2] = { 0 };
		Get(dev, pool, i, 1, sizeof(s), s, sizeof(s), VK_QUERY_RESULT_64_BIT); Get(dev, tpool, 2 * i, 2, sizeof(t), t, 8, VK_QUERY_RESULT_64_BIT);
		fprintf(out, "P %u %u %u %u %u %llu %llu %.3f\n", seen[i].w, seen[i].h, seen[i].col, seen[i].smp, seen[i].fmt, (unsigned long long)s[1], (unsigned long long)s[0], (double)(t[1] - t[0]) / 1e6); }
	fflush(out); used = 0;
	pthread_mutex_unlock(&mu);
	return Present(q, p);
}
static VKAPI_ATTR VkResult VKAPI_CALL my_CRP(VkDevice d, const VkRenderPassCreateInfo *c, const VkAllocationCallbacks *a, VkRenderPass *r) {
	VkResult x = CRP(d, c, a, r); pthread_mutex_lock(&mu);
	if (!x && nrp < 8192) { rps[nrp].rp = *r; rps[nrp].col = c->subpassCount ? c->pSubpasses[0].colorAttachmentCount : 0; rps[nrp].smp = c->attachmentCount ? c->pAttachments[0].samples : 0; rps[nrp].fmt = c->attachmentCount ? c->pAttachments[0].format : 0; nrp++; }
	pthread_mutex_unlock(&mu); return x;
}
static VKAPI_ATTR VkResult VKAPI_CALL my_CRP2(VkDevice d, const VkRenderPassCreateInfo2 *c, const VkAllocationCallbacks *a, VkRenderPass *r) {
	VkResult x = CRP2(d, c, a, r); pthread_mutex_lock(&mu);
	if (!x && nrp < 8192) { rps[nrp].rp = *r; rps[nrp].col = c->subpassCount ? c->pSubpasses[0].colorAttachmentCount : 0; rps[nrp].smp = c->attachmentCount ? c->pAttachments[0].samples : 0; rps[nrp].fmt = c->attachmentCount ? c->pAttachments[0].format : 0; nrp++; }
	pthread_mutex_unlock(&mu); return x;
}
static VKAPI_ATTR VkResult VKAPI_CALL my_CreateDevice(VkPhysicalDevice pd, const VkDeviceCreateInfo *ci, const VkAllocationCallbacks *a, VkDevice *d) {
	VkLayerDeviceCreateInfo *l = (VkLayerDeviceCreateInfo *)ci->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO)) l = (VkLayerDeviceCreateInfo *)l->pNext;
	PFN_vkGetInstanceProcAddr g = l->u.pLayerInfo->pfnNextGetInstanceProcAddr; gdpa = l->u.pLayerInfo->pfnNextGetDeviceProcAddr; l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	VkDeviceCreateInfo c = *ci; VkPhysicalDeviceFeatures f; 
	if (c.pEnabledFeatures) { f = *c.pEnabledFeatures; f.pipelineStatisticsQuery = 1; c.pEnabledFeatures = &f; }
	for (VkBaseOutStructure *n = (VkBaseOutStructure *)c.pNext; n; n = n->pNext) if (n->sType == VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2) ((VkPhysicalDeviceFeatures2 *)n)->features.pipelineStatisticsQuery = 1;
	PFN_vkCreateDevice next = (PFN_vkCreateDevice)g(inst, "vkCreateDevice"); VkResult r = next(pd, &c, a, d); if (r) return r;
	dev = *d;
#define G(v, n) v = (PFN_vk##n)gdpa(dev, "vk" #n)
	G(BeginRP, CmdBeginRenderPass); G(EndRP, CmdEndRenderPass); G(Present, QueuePresentKHR); G(CRP, CreateRenderPass); G(CRP2, CreateRenderPass2KHR); if (!CRP2) CRP2 = (PFN_vkCreateRenderPass2KHR)gdpa(dev, "vkCreateRenderPass2");
	G(Reset, CmdResetQueryPool); G(BeginQ, CmdBeginQuery); G(EndQ, CmdEndQuery); G(Stamp, CmdWriteTimestamp); G(Get, GetQueryPoolResults); G(Idle, DeviceWaitIdle); G(CQP, CreateQueryPool);
	VkQueryPoolCreateInfo q = { VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO, 0, 0, VK_QUERY_TYPE_PIPELINE_STATISTICS, MAXQ, VK_QUERY_PIPELINE_STATISTIC_CLIPPING_PRIMITIVES_BIT | VK_QUERY_PIPELINE_STATISTIC_FRAGMENT_SHADER_INVOCATIONS_BIT };
	if (CQP(dev, &q, 0, &pool)) pool = 0; q.queryType = VK_QUERY_TYPE_TIMESTAMP; q.queryCount = 2 * MAXQ; q.pipelineStatistics = 0; CQP(dev, &q, 0, &tpool);
	return r;
}
static VKAPI_ATTR VkResult VKAPI_CALL my_CreateInstance(const VkInstanceCreateInfo *ci, const VkAllocationCallbacks *a, VkInstance *i) {
	VkLayerInstanceCreateInfo *l = (VkLayerInstanceCreateInfo *)ci->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO)) l = (VkLayerInstanceCreateInfo *)l->pNext;
	gipa = l->u.pLayerInfo->pfnNextGetInstanceProcAddr; l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	VkResult r = ((PFN_vkCreateInstance)gipa(0, "vkCreateInstance"))(ci, a, i); inst = *i; return r;
}
EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL dots_gdpa(VkDevice d, const char *n);
EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL dots_gipa(VkInstance i, const char *n);
static PFN_vkVoidFunction mine(const char *n) {
#define M(s, f) if (!strcmp(n, s)) return (PFN_vkVoidFunction)f
	M("vkCreateDevice", my_CreateDevice); M("vkCreateInstance", my_CreateInstance); M("vkGetDeviceProcAddr", dots_gdpa); M("vkGetInstanceProcAddr", dots_gipa);
	M("vkCmdBeginRenderPass", my_BeginRP); M("vkCmdEndRenderPass", my_EndRP); M("vkQueuePresentKHR", my_Present); M("vkCreateRenderPass", my_CRP); M("vkCreateRenderPass2KHR", my_CRP2); M("vkCreateRenderPass2", my_CRP2);
	return 0;
}
EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL dots_gdpa(VkDevice d, const char *n) { PFN_vkVoidFunction f = gdpa(d, n); PFN_vkVoidFunction m = mine(n); return f && m ? m : f; }
EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL dots_gipa(VkInstance i, const char *n) { PFN_vkVoidFunction m = mine(n); return m ? m : gipa(i, n); }
