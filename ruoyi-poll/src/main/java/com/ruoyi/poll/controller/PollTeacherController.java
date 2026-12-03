package com.ruoyi.poll.controller;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.poll.domain.PollTeacherInfo;
import com.ruoyi.poll.service.IPollTeacherSyncService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 教师信息同步（数据中心 api，按需触发）
 * <p>
 * 方案见 docs/db-design/UNIFIED-AUTH-DATA-API-2026-12-03.md；默认关闭，配置齐全后由
 * poll:sync:run 权限持有者手动拉取。
 */
@Tag(name = "测评-教师信息同步")
@RestController
@RequestMapping("/poll/teacher")
public class PollTeacherController extends BaseController
{
    @Autowired
    private IPollTeacherSyncService pollTeacherSyncService;

    @PreAuthorize("@ss.hasPermi('poll:sync:list')")
    @Operation(summary = "教师同步开关状态")
    @GetMapping("/config")
    public AjaxResult config()
    {
        AjaxResult ajax = success();
        ajax.put("enabled", pollTeacherSyncService.isEnabled());
        return ajax;
    }

    @PreAuthorize("@ss.hasPermi('poll:sync:list')")
    @Operation(summary = "本地教师信息")
    @GetMapping("/list")
    public TableDataInfo list(PollTeacherInfo query)
    {
        startPage();
        return getDataTable(pollTeacherSyncService.selectTeacherList(query));
    }

    @PreAuthorize("@ss.hasPermi('poll:sync:run')")
    @Log(title = "教师信息同步", businessType = BusinessType.UPDATE)
    @Operation(summary = "按需同步教师信息（数据中心 api）")
    @PostMapping("/sync")
    public AjaxResult sync()
    {
        int count = pollTeacherSyncService.syncTeachers();
        return success("教师信息同步完成，写入 " + count + " 条");
    }
}
