package com.ruoyi.poll.service.impl;

import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollTargetRow;
import com.ruoyi.poll.domain.vo.PollTargetVo;
import com.ruoyi.poll.service.IPollTargetService;
import com.ruoyi.poll.support.PollGuard;
import com.ruoyi.poll.support.domain.PollDomain;
import com.ruoyi.poll.support.domain.PollDomainRouter;

/**
 * 对象管理（M3，v3.1）
 * <p>
 * 这里只做两件事：批次可编辑校验 + 路由到对应域；
 * 班子/干部的字段规则、唯一键、Excel 列差异都在 PollDomain 实现内部。
 */
@Service
public class PollTargetServiceImpl implements IPollTargetService
{
    @Autowired
    private PollDomainRouter domainRouter;

    @Autowired
    private PollGuard pollGuard;

    private PollDomain domain(TargetType type)
    {
        return domainRouter.domain(type);
    }

    @Override
    public List<PollTargetRow> selectTargetList(TargetType type, PollTargetVo query)
    {
        if (query == null || query.getBatchId() == null)
        {
            throw new ServiceException("请先选择届");
        }
        return domain(type).selectTargetList(query);
    }

    @Override
    public PollTargetRow selectTargetById(TargetType type, Long batchId, Long id)
    {
        if (batchId == null || id == null)
        {
            throw new ServiceException("缺少参数");
        }
        return domain(type).selectTargetById(batchId, id);
    }

    @Override
    public int insertTarget(TargetType type, PollTargetVo target)
    {
        pollGuard.assertEditable(target.getBatchId());
        return domain(type).insertTarget(target);
    }

    @Override
    public int updateTarget(TargetType type, PollTargetVo target)
    {
        pollGuard.assertEditable(target.getBatchId());
        return domain(type).updateTarget(target);
    }

    @Override
    public int updateStatus(TargetType type, Long batchId, Long id, String status)
    {
        if (id == null)
        {
            throw new ServiceException("缺少对象 id");
        }
        pollGuard.assertEditable(batchId);
        if (StringUtils.isNotEmpty(status) && !"0".equals(status) && !"1".equals(status))
        {
            throw new ServiceException("状态只能是 0（启用）或 1（停用）");
        }
        return domain(type).updateTargetStatus(batchId, id, status);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteTargets(TargetType type, Long batchId, Long[] ids)
    {
        if (ids == null || ids.length == 0)
        {
            return 0;
        }
        pollGuard.assertEditable(batchId);
        return domain(type).deleteTargets(batchId, ids);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String importTargets(TargetType type, Long batchId, MultipartFile file) throws Exception
    {
        pollGuard.assertEditable(batchId);
        return domain(type).importTargets(batchId, file);
    }

    @Override
    public void importTemplate(TargetType type, HttpServletResponse response)
    {
        domain(type).importTemplate(response);
    }

    @Override
    public void exportTargets(TargetType type, HttpServletResponse response, PollTargetVo query)
    {
        domain(type).exportTargets(response, query);
    }
}