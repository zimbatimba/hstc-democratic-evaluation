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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollTargetRow;
import com.ruoyi.poll.domain.vo.PollTargetVo;
import com.ruoyi.poll.service.IPollTargetService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 对象管理（M3，v3.1）
 * <p>
 * 班子 / 干部两套表，用路径 /{bz|gb} 区分；Controller 不再按类型分支，统一交给 PollDomain。
 */
@Tag(name = "测评-对象")
@RestController
@RequestMapping("/poll/target")
public class PollTargetController extends BaseController
{
    @Autowired
    private IPollTargetService pollTargetService;

    private TargetType parseType(String type)
    {
        TargetType targetType = TargetType.fromPath(type);
        if (targetType == null)
        {
            throw new ServiceException("对象类型只能是 bz 或 gb");
        }
        return targetType;
    }

    @PreAuthorize("@ss.hasPermi('poll:target:list')")
    @Operation(summary = "对象列表（班子/干部）")
    @GetMapping("/{type}/list")
    public TableDataInfo list(@PathVariable("type") String type, PollTargetVo query)
    {
        startPage();
        List<PollTargetRow> list = pollTargetService.selectTargetList(parseType(type), query);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:target:query')")
    @Operation(summary = "对象详情")
    @GetMapping("/{type}/{id}")
    public AjaxResult getInfo(@PathVariable("type") String type,
            @PathVariable("id") Long id, @RequestParam("batchId") Long batchId)
    {
        return success(pollTargetService.selectTargetById(parseType(type), batchId, id));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:add')")
    @Log(title = "测评对象", businessType = BusinessType.INSERT)
    @Operation(summary = "新增对象")
    @PostMapping("/{type}")
    public AjaxResult add(@PathVariable("type") String type, @RequestBody PollTargetVo target)
    {
        return toAjax(pollTargetService.insertTarget(parseType(type), target));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:edit')")
    @Log(title = "测评对象", businessType = BusinessType.UPDATE)
    @Operation(summary = "修改对象")
    @PutMapping("/{type}")
    public AjaxResult edit(@PathVariable("type") String type, @RequestBody PollTargetVo target)
    {
        return toAjax(pollTargetService.updateTarget(parseType(type), target));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:edit')")
    @Log(title = "测评对象", businessType = BusinessType.UPDATE)
    @Operation(summary = "启用/停用对象")
    @PutMapping("/{type}/{id}/status")
    public AjaxResult changeStatus(@PathVariable("type") String type, @PathVariable("id") Long id,
            @RequestParam("batchId") Long batchId, @RequestParam("status") String status)
    {
        return toAjax(pollTargetService.updateStatus(parseType(type), batchId, id, status));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:remove')")
    @Log(title = "测评对象", businessType = BusinessType.DELETE)
    @Operation(summary = "删除对象（有票拒绝）")
    @DeleteMapping("/{type}/{ids}")
    public AjaxResult remove(@PathVariable("type") String type, @PathVariable("ids") Long[] ids,
            @RequestParam("batchId") Long batchId)
    {
        return toAjax(pollTargetService.deleteTargets(parseType(type), batchId, ids));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:import')")
    @Log(title = "测评对象", businessType = BusinessType.IMPORT)
    @Operation(summary = "导入对象（按名称/工号 upsert）")
    @PostMapping("/{type}/importData")
    public AjaxResult importData(@PathVariable("type") String type,
            MultipartFile file, @RequestParam("batchId") Long batchId) throws Exception
    {
        return success(pollTargetService.importTargets(parseType(type), batchId, file));
    }

    @PreAuthorize("@ss.hasPermi('poll:target:import')")
    @Operation(summary = "下载导入模板")
    @PostMapping("/{type}/importTemplate")
    public void importTemplate(@PathVariable("type") String type, HttpServletResponse response)
    {
        pollTargetService.importTemplate(parseType(type), response);
    }

    @PreAuthorize("@ss.hasPermi('poll:target:export')")
    @Log(title = "测评对象", businessType = BusinessType.EXPORT)
    @Operation(summary = "导出对象")
    @PostMapping("/{type}/export")
    public void export(@PathVariable("type") String type, HttpServletResponse response, PollTargetVo query)
    {
        pollTargetService.exportTargets(parseType(type), response, query);
    }
}