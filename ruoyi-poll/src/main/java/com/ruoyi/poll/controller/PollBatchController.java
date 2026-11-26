package com.ruoyi.poll.controller;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.poll.domain.PollBatch;
import com.ruoyi.poll.service.IPollBatchService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 届次管理（M1，v3.1）
 */
@Tag(name = "测评-届次")
@RestController
@RequestMapping("/poll/batch")
public class PollBatchController extends BaseController
{
    @Autowired
    private IPollBatchService pollBatchService;

    @PreAuthorize("@ss.hasPermi('poll:batch:list')")
    @Operation(summary = "届次列表")
    @GetMapping("/list")
    public AjaxResult list(PollBatch query)
    {
        List<PollBatch> list = pollBatchService.selectPollBatchList(query);
        return success(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:list')")
    @Operation(summary = "届次详情")
    @GetMapping("/{id}")
    public AjaxResult getInfo(@PathVariable("id") Long id)
    {
        return success(pollBatchService.selectPollBatchById(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:add')")
    @Log(title = "测评届次", businessType = BusinessType.INSERT)
    @Operation(summary = "新增届次")
    @PostMapping
    public AjaxResult add(@RequestBody PollBatch batch)
    {
        pollBatchService.insertPollBatch(batch);
        return success(batch);
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:edit')")
    @Log(title = "测评届次", businessType = BusinessType.UPDATE)
    @Operation(summary = "修改届次（仅名称/年份）")
    @PutMapping
    public AjaxResult edit(@RequestBody PollBatch batch)
    {
        return toAjax(pollBatchService.updatePollBatch(batch));
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:edit')")
    @Log(title = "测评届次", businessType = BusinessType.UPDATE)
    @Operation(summary = "结束届（两个任务都结束后）")
    @PostMapping("/{id}/finish")
    public AjaxResult finish(@PathVariable("id") Long id)
    {
        return toAjax(pollBatchService.finishBatch(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:edit')")
    @Log(title = "测评届次", businessType = BusinessType.INSERT)
    @Operation(summary = "从上一届复制名册与对象")
    @PostMapping("/copy/{batchId}")
    public AjaxResult copy(@PathVariable("batchId") Long batchId, @RequestParam("fromBatchId") Long fromBatchId)
    {
        return success(pollBatchService.copyRoster(batchId, fromBatchId));
    }

    @PreAuthorize("@ss.hasPermi('poll:batch:remove')")
    @Log(title = "测评届次", businessType = BusinessType.DELETE)
    @Operation(summary = "删除届（有票拒绝）")
    @DeleteMapping("/{batchId}")
    public AjaxResult remove(@PathVariable("batchId") Long batchId)
    {
        return toAjax(pollBatchService.deleteBatch(batchId));
    }
}
