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
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.poll.domain.PollUser;
import com.ruoyi.poll.domain.vo.PollUserItem;
import com.ruoyi.poll.service.IPollUserService;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * 名册管理（M2，v3.1）
 */
@Tag(name = "测评-名册")
@RestController
@RequestMapping("/poll/roster")
public class PollUserController extends BaseController
{
    @Autowired
    private IPollUserService pollUserService;

    @PreAuthorize("@ss.hasPermi('poll:roster:list')")
    @Operation(summary = "名册列表（含班子/干部完成情况）")
    @GetMapping("/list")
    public TableDataInfo list(PollUserItem query)
    {
        startPage();
        List<PollUserItem> list = pollUserService.selectPollUserList(query);
        return getDataTable(list);
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:list')")
    @Operation(summary = "单位下拉")
    @GetMapping("/units")
    public AjaxResult units(@RequestParam("batchId") Long batchId)
    {
        return success(pollUserService.selectUnitList(batchId));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:query')")
    @Operation(summary = "名册详情")
    @GetMapping("/{id}")
    public AjaxResult getInfo(@PathVariable("id") Long id, @RequestParam("batchId") Long batchId)
    {
        return success(pollUserService.selectPollUserById(batchId, id));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:add')")
    @Log(title = "评议人名册", businessType = BusinessType.INSERT)
    @Operation(summary = "新增评议人")
    @PostMapping
    public AjaxResult add(@RequestBody PollUser pollUser)
    {
        return toAjax(pollUserService.insertPollUser(pollUser));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:edit')")
    @Log(title = "评议人名册", businessType = BusinessType.UPDATE)
    @Operation(summary = "修改评议人（工号不可改）")
    @PutMapping
    public AjaxResult edit(@RequestBody PollUser pollUser)
    {
        return toAjax(pollUserService.updatePollUser(pollUser));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:edit')")
    @Log(title = "评议人名册", businessType = BusinessType.UPDATE)
    @Operation(summary = "启用/停用")
    @PutMapping("/{id}/status")
    public AjaxResult changeStatus(@PathVariable("id") Long id,
            @RequestParam("batchId") Long batchId, @RequestParam("status") String status)
    {
        return toAjax(pollUserService.updateStatus(batchId, id, status));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:remove')")
    @Log(title = "评议人名册", businessType = BusinessType.DELETE)
    @Operation(summary = "删除评议人（有票拒绝）")
    @DeleteMapping("/{ids}")
    public AjaxResult remove(@PathVariable("ids") Long[] ids, @RequestParam("batchId") Long batchId)
    {
        return toAjax(pollUserService.deletePollUserByIds(batchId, ids));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:import')")
    @Log(title = "评议人名册", businessType = BusinessType.IMPORT)
    @Operation(summary = "导入评议人（按工号 upsert）")
    @PostMapping("/importData")
    public AjaxResult importData(MultipartFile file, @RequestParam("batchId") Long batchId) throws Exception
    {
        ExcelUtil<PollUser> util = new ExcelUtil<>(PollUser.class);
        List<PollUser> list = util.importExcel(file.getInputStream());
        return success(pollUserService.importUsers(batchId, list));
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:import')")
    @Operation(summary = "下载导入模板")
    @PostMapping("/importTemplate")
    public void importTemplate(HttpServletResponse response)
    {
        new ExcelUtil<>(PollUser.class).importTemplateExcel(response, "评议人名册");
    }

    @PreAuthorize("@ss.hasPermi('poll:roster:export')")
    @Log(title = "评议人名册", businessType = BusinessType.EXPORT)
    @Operation(summary = "导出名册")
    @PostMapping("/export")
    public void export(HttpServletResponse response, PollUserItem query)
    {
        List<PollUserItem> list = pollUserService.selectPollUserList(query);
        new ExcelUtil<>(PollUserItem.class).exportExcel(response, list, "评议人名册");
    }
}
