package com.ruoyi.poll.controller;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollFrozenTaskVo;
import com.ruoyi.poll.service.IPollWeightService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 权重规则（M4，v3.1）
 */
@Tag(name = "测评-权重")
@RestController
@RequestMapping("/poll/weight")
public class PollWeightController extends BaseController
{
    @Autowired
    private IPollWeightService pollWeightService;

    @PreAuthorize("@ss.hasPermi('poll:weight:list')")
    @Operation(summary = "权重规则列表（6 行）")
    @GetMapping("/list")
    public AjaxResult list()
    {
        List<PollWeightRule> list = pollWeightService.selectWeightList();
        return success(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:weight:list')")
    @Operation(summary = "已冻结权重的任务")
    @GetMapping("/frozen-tasks")
    public AjaxResult frozenTasks()
    {
        List<PollFrozenTaskVo> list = pollWeightService.selectFrozenTasks();
        return success(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:weight:edit')")
    @Log(title = "权重规则", businessType = BusinessType.UPDATE)
    @Operation(summary = "批量保存 6 行权重")
    @PutMapping
    public AjaxResult save(@RequestBody List<PollWeightRule> rules)
    {
        return success(pollWeightService.saveWeights(rules));
    }

    @PreAuthorize("@ss.hasPermi('poll:weight:list')")
    @Operation(summary = "查看任务冻结的权重")
    @GetMapping("/frozen/{taskId}")
    public AjaxResult frozen(@PathVariable("taskId") Long taskId)
    {
        return success(pollWeightService.selectFrozen(taskId));
    }
}
