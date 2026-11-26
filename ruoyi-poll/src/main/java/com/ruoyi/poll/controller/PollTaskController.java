package com.ruoyi.poll.controller;

import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.vo.PollUnsentItem;
import com.ruoyi.poll.service.IPollTaskService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 任务与下发（M5，v3.1）
 */
@Tag(name = "测评-任务")
@RestController
@RequestMapping("/poll/task")
public class PollTaskController extends BaseController
{
    @Autowired
    private IPollTaskService pollTaskService;

    private TargetType parseType(String type)
    {
        TargetType targetType = TargetType.fromPath(type);
        if (targetType == null)
        {
            throw new ServiceException("任务类型只能是 bz 或 gb");
        }
        return targetType;
    }

    @PreAuthorize("@ss.hasPermi('poll:task:list')")
    @Operation(summary = "任务列表")
    @GetMapping("/list")
    public TableDataInfo list(PollTask query)
    {
        startPage();
        List<PollTask> list = pollTaskService.selectPollTaskList(query);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:task:list')")
    @Operation(summary = "当前进行中的任务")
    @GetMapping("/current/{type}")
    public AjaxResult current(@PathVariable("type") String type)
    {
        return success(pollTaskService.selectCurrentTask((long) parseType(type).getCode()));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:add')")
    @Log(title = "测评任务", businessType = BusinessType.INSERT)
    @Operation(summary = "新增任务")
    @PostMapping
    public AjaxResult add(@RequestBody PollTask task)
    {
        task.setCreateBy(getUsername());
        return toAjax(pollTaskService.insertPollTask(task));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:edit')")
    @Log(title = "测评任务", businessType = BusinessType.UPDATE)
    @Operation(summary = "任务不支持直接修改")
    @PutMapping
    public AjaxResult edit(@RequestBody PollTask task)
    {
        return toAjax(pollTaskService.updatePollTask(task));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:remove')")
    @Log(title = "测评任务", businessType = BusinessType.DELETE)
    @Operation(summary = "删除任务（有票/已归档拒绝）")
    @DeleteMapping("/{ids}")
    public AjaxResult remove(@PathVariable("ids") Long[] ids)
    {
        return toAjax(pollTaskService.deletePollTaskByIds(ids));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:dispatch')")
    @Log(title = "测评任务", businessType = BusinessType.UPDATE)
    @Operation(summary = "下发：生成待办并冻结权重")
    @PostMapping("/{id}/dispatch")
    public AjaxResult dispatch(@PathVariable("id") Long id)
    {
        return success(pollTaskService.dispatch(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:dispatch')")
    @Log(title = "测评任务", businessType = BusinessType.UPDATE)
    @Operation(summary = "撤回下发（仅无票）")
    @PostMapping("/{id}/withdraw")
    public AjaxResult withdraw(@PathVariable("id") Long id)
    {
        return success(pollTaskService.withdraw(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:list')")
    @Operation(summary = "进度")
    @GetMapping("/{id}/progress")
    public AjaxResult progress(@PathVariable("id") Long id)
    {
        return success(pollTaskService.progress(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:list')")
    @Operation(summary = "对账")
    @GetMapping("/{id}/reconcile")
    public AjaxResult reconcile(@PathVariable("id") Long id)
    {
        return success(pollTaskService.reconcile(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:edit')")
    @Log(title = "测评任务", businessType = BusinessType.UPDATE)
    @Operation(summary = "结束并归档")
    @PostMapping("/{id}/finish")
    public AjaxResult finish(@PathVariable("id") Long id)
    {
        return success(pollTaskService.finish(id));
    }

    @PreAuthorize("@ss.hasPermi('poll:task:export')")
    @Log(title = "未交名单", businessType = BusinessType.EXPORT)
    @Operation(summary = "导出未交名单")
    @PostMapping("/{id}/unsent/export")
    public void exportUnsent(@PathVariable("id") Long id, HttpServletResponse response)
    {
        List<PollUnsentItem> list = pollTaskService.selectUnsubmitted(id);
        new ExcelUtil<>(PollUnsentItem.class).exportExcel(response, list, "未交名单");
    }
}
