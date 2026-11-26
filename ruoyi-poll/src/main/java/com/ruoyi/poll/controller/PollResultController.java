package com.ruoyi.poll.controller;

import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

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
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.poll.domain.vo.PollItemScoreRow;
import com.ruoyi.poll.domain.vo.ScoreRowVo;
import com.ruoyi.poll.service.IPollResultService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 结果统计（M7，v3.1）
 * <p>
 * 只出汇总，不出个人答卷；导出不含“谁投了谁”。
 */
@Tag(name = "测评-结果")
@RestController
@RequestMapping("/poll/result")
public class PollResultController extends BaseController
{
    @Autowired
    private IPollResultService pollResultService;

    @PreAuthorize("@ss.hasPermi('poll:result:list')")
    @Operation(summary = "得分列表（含排名/样本不足/无有效评价）")
    @GetMapping("/score")
    public AjaxResult score(@RequestParam("taskId") Long taskId)
    {
        List<ScoreRowVo> list = pollResultService.selectScoreList(taskId);
        return success(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:result:list')")
    @Operation(summary = "某对象分项统计")
    @GetMapping("/items")
    public AjaxResult items(@RequestParam("taskId") Long taskId, @RequestParam("targetId") Long targetId)
    {
        return success(pollResultService.statItems(taskId, targetId));
    }

    @PreAuthorize("@ss.hasPermi('poll:result:list')")
    @Operation(summary = "参评率")
    @GetMapping("/participation")
    public AjaxResult participation(@RequestParam("taskId") Long taskId)
    {
        return success(pollResultService.participation(taskId));
    }

    @PreAuthorize("@ss.hasPermi('poll:result:export')")
    @Log(title = "测评结果", businessType = BusinessType.EXPORT)
    @Operation(summary = "导出结果汇总")
    @PostMapping("/export")
    public void export(HttpServletResponse response, @RequestParam("taskId") Long taskId)
    {
        List<ScoreRowVo> list = pollResultService.selectScoreList(taskId);
        new ExcelUtil<>(ScoreRowVo.class).exportExcel(response, list, "测评结果");
    }

    @PreAuthorize("@ss.hasPermi('poll:result:export')")
    @Log(title = "分项得票", businessType = BusinessType.EXPORT)
    @Operation(summary = "导出分项得票（长表）")
    @PostMapping("/items/export")
    public void exportItems(HttpServletResponse response, @RequestParam("taskId") Long taskId)
    {
        List<PollItemScoreRow> list = pollResultService.selectItemScoreRows(taskId);
        new ExcelUtil<>(PollItemScoreRow.class).exportExcel(response, list, "分项得票");
    }
}
