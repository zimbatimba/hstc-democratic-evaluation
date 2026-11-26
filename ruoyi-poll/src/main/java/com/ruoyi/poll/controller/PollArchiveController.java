package com.ruoyi.poll.controller;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.poll.domain.vo.PollArchiveTargetRow;
import com.ruoyi.poll.domain.vo.PollArchiveUserRow;
import com.ruoyi.poll.service.IPollArchiveQueryService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 档案查询（M8，v3.1）：只读，不占独立菜单
 */
@Tag(name = "测评-档案")
@RestController
@RequestMapping("/poll/archive")
public class PollArchiveController extends BaseController
{
    @Autowired
    private IPollArchiveQueryService pollArchiveQueryService;

    @PreAuthorize("@ss.hasPermi('poll:roster:query')")
    @Operation(summary = "评议人历届参评")
    @GetMapping("/user/{gh}")
    public AjaxResult userHistory(@PathVariable("gh") String gh)
    {
        List<PollArchiveUserRow> rows = pollArchiveQueryService.userHistory(gh);
        return success(rows);
    }

    @PreAuthorize("@ss.hasPermi('poll:target:query')")
    @Operation(summary = "干部对象历届成绩")
    @GetMapping("/target/gb/{gh}")
    public AjaxResult gbTargetHistory(@PathVariable("gh") String gh)
    {
        List<PollArchiveTargetRow> rows = pollArchiveQueryService.gbTargetHistory(gh);
        return success(rows);
    }

    @PreAuthorize("@ss.hasPermi('poll:target:query')")
    @Operation(summary = "班子对象当前届成绩")
    @GetMapping("/target/bz/{id}")
    public AjaxResult bzTargetHistory(@PathVariable("id") Long id, @RequestParam("batchId") Long batchId)
    {
        List<PollArchiveTargetRow> rows = pollArchiveQueryService.bzTargetHistory(id, batchId);
        return success(rows);
    }
}
