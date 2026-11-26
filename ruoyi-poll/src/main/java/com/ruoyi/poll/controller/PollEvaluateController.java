package com.ruoyi.poll.controller;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollSubmitBo;
import com.ruoyi.poll.service.IPollRosterEvalService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 在线测评（M6，v3.1）：所有登录用户可访问，不需要额外权限点。
 */
@Tag(name = "测评-填表")
@RestController
@RequestMapping("/poll/evaluate")
public class PollEvaluateController extends BaseController
{
    @Autowired
    private IPollRosterEvalService pollRosterEvalService;

    private TargetType parseType(String type)
    {
        TargetType targetType = TargetType.fromPath(type);
        if (targetType == null)
        {
            throw new ServiceException("测评类型只能是 bz 或 gb");
        }
        return targetType;
    }

    @Operation(summary = "我的待办（只查自己的、未交的）")
    @GetMapping("/pending")
    public TableDataInfo pending(@RequestParam("type") String type,
            @RequestParam(value = "pageNum", defaultValue = "1") Integer pageNum,
            @RequestParam(value = "pageSize", defaultValue = "10") Integer pageSize)
    {
        List<PollEvalItem> list = pollRosterEvalService.selectPending(
                parseType(type), pageNum == null ? 1 : pageNum, pageSize == null ? 10 : pageSize);
        return getDataTable(list);
    }

    @Operation(summary = "打开测评表单")
    @GetMapping("/form/{type}/{detailId}")
    public AjaxResult form(@PathVariable("type") String type, @PathVariable("detailId") Long detailId)
    {
        return success(pollRosterEvalService.selectForm(parseType(type), detailId));
    }

    @Operation(summary = "提交测评")
    @PostMapping("/submit")
    public AjaxResult submit(@RequestBody PollSubmitBo bo)
    {
        pollRosterEvalService.submit(bo);
        return success("提交成功，感谢您的参与");
    }

    @Operation(summary = "我的完成率")
    @GetMapping("/progress")
    public AjaxResult progress()
    {
        return success(pollRosterEvalService.progress());
    }
}
