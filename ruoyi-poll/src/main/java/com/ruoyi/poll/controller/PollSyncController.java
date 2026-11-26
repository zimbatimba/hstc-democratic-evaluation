package com.ruoyi.poll.controller;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.poll.domain.SysUserSync;
import com.ruoyi.poll.domain.vo.PollAccountRow;
import com.ruoyi.poll.service.IPollSyncService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 账号同步（M9，P1）
 */
@Tag(name = "测评-账号同步")
@RestController
@RequestMapping("/poll/sync")
public class PollSyncController extends BaseController
{
    @Autowired
    private IPollSyncService pollSyncService;

    @PreAuthorize("@ss.hasPermi('poll:sync:list')")
    @Operation(summary = "待建号名单")
    @GetMapping("/pending")
    public AjaxResult pending(@RequestParam("batchId") Long batchId)
    {
        List<PollAccountRow> list = pollSyncService.selectPending(batchId);
        return success(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:sync:list')")
    @Operation(summary = "同步日志")
    @GetMapping("/log")
    public TableDataInfo log(SysUserSync query)
    {
        startPage();
        List<SysUserSync> list = pollSyncService.selectLog(query);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:sync:run')")
    @Log(title = "账号同步", businessType = BusinessType.INSERT)
    @Operation(summary = "按名册批量建号")
    @PostMapping("/run")
    public AjaxResult run(@RequestParam("batchId") Long batchId)
    {
        return success(pollSyncService.run(batchId));
    }
}
