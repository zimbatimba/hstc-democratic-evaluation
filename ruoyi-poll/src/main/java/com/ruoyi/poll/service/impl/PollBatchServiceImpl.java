package com.ruoyi.poll.service.impl;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.domain.PollBatch;
import com.ruoyi.poll.mapper.PollBatchMapper;
import com.ruoyi.poll.service.IPollBatchService;
import com.ruoyi.poll.support.PollGuard;

/**
 * 届次管理（M1，v3.1）
 * <p>
 * 规则：
 * 1) 届名称唯一；同一时间只允许一个进行中的届；
 * 2) 已下发（存在 detail）后，届名称/年份只读；
 * 3) 结束届前，两个任务都必须已结束；
 * 4) 有票的届不能删除。
 */
@Service
public class PollBatchServiceImpl implements IPollBatchService
{
    @Autowired
    private PollBatchMapper pollBatchMapper;

    @Autowired
    private PollGuard pollGuard;

    @Override
    public List<PollBatch> selectPollBatchList(PollBatch query)
    {
        return pollBatchMapper.selectPollBatchList(query);
    }

    @Override
    public PollBatch selectPollBatchById(Long id)
    {
        return pollBatchMapper.selectPollBatchById(id);
    }

    @Override
    public int insertPollBatch(PollBatch batch)
    {
        String name = batch.getBatchName() == null ? null : batch.getBatchName().trim();
        if (name == null || name.isEmpty())
        {
            throw new ServiceException("届名称不能为空");
        }
        if (pollBatchMapper.countByName(name, null) > 0)
        {
            throw new ServiceException("届名称已存在：" + name);
        }
        // 同一时间只允许一个进行中的届，工作台只展示这一个
        if (pollBatchMapper.countRunning(null) > 0)
        {
            throw new ServiceException("已有进行中的届，请先结束它再新建");
        }
        batch.setBatchName(name);
        batch.setStatus(0);
        return pollBatchMapper.insertPollBatch(batch);
    }

    @Override
    public int updatePollBatch(PollBatch batch)
    {
        if (batch.getId() == null)
        {
            throw new ServiceException("缺少届 id");
        }
        // 下发后届的名称/年份锁定，避免历史数据口径变化
        pollGuard.assertEditable(batch.getId());

        String name = batch.getBatchName() == null ? null : batch.getBatchName().trim();
        if ((name == null || name.isEmpty()) && batch.getBatchYear() == null)
        {
            throw new ServiceException("没有要修改的内容");
        }
        if (name != null && !name.isEmpty() && pollBatchMapper.countByName(name, batch.getId()) > 0)
        {
            throw new ServiceException("届名称已存在：" + name);
        }
        // 状态只能通过「结束届」流转，禁止 update 直接改
        batch.setStatus(null);
        batch.setBatchName(name);
        return pollBatchMapper.updatePollBatch(batch);
    }

    @Override
    public int finishBatch(Long batchId)
    {
        if (batchId == null)
        {
            throw new ServiceException("缺少届参数");
        }
        PollBatch batch = pollBatchMapper.selectPollBatchById(batchId);
        if (batch == null)
        {
            throw new ServiceException("届不存在");
        }
        if (batch.getStatus() != null && batch.getStatus().intValue() == 1)
        {
            throw new ServiceException("该届已结束");
        }
        int unfinished = pollBatchMapper.countUnfinishedTasks(batchId);
        if (unfinished > 0)
        {
            throw new ServiceException("还有 " + unfinished + " 个任务未结束，不能结束本届");
        }
        return pollBatchMapper.updateBatchStatus(batchId, 1);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String copyRoster(Long batchId, Long fromBatchId)
    {
        if (batchId == null || fromBatchId == null)
        {
            throw new ServiceException("缺少届参数");
        }
        if (batchId.equals(fromBatchId))
        {
            throw new ServiceException("来源届不能是自己");
        }
        pollGuard.assertEditable(batchId);
        PollBatch from = pollBatchMapper.selectPollBatchById(fromBatchId);
        if (from == null)
        {
            throw new ServiceException("来源届不存在");
        }
        if (pollBatchMapper.countUsers(batchId) > 0 || pollBatchMapper.countTargets(batchId) > 0)
        {
            throw new ServiceException("本届已经有名册或对象了，如需重新复制请先删除");
        }
        int users = pollBatchMapper.copyUsersFromBatch(batchId, fromBatchId);
        int bz = pollBatchMapper.copyBzTargetsFromBatch(batchId, fromBatchId);
        int gb = pollBatchMapper.copyGbTargetsFromBatch(batchId, fromBatchId);
        return "已复制评议人 " + users + " 人、班子 " + bz + " 个、干部 " + gb + " 个";
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteBatch(Long batchId)
    {
        if (batchId == null)
        {
            throw new ServiceException("缺少届参数");
        }
        PollBatch batch = pollBatchMapper.selectPollBatchById(batchId);
        if (batch == null)
        {
            throw new ServiceException("届不存在");
        }
        int votes = pollBatchMapper.countVotes(batchId);
        if (votes > 0)
        {
            throw new ServiceException("本届已有 " + votes + " 张投票，不能删除；如不再测评，请结束本届");
        }
        // 无票时允许删：先清明细，再删任务、名册、对象，最后删届
        pollBatchMapper.deleteBzDetailsByBatch(batchId);
        pollBatchMapper.deleteGbDetailsByBatch(batchId);
        pollBatchMapper.deleteTasksByBatch(batchId);
        pollBatchMapper.deleteUsersByBatch(batchId);
        pollBatchMapper.deleteBzTargetsByBatch(batchId);
        pollBatchMapper.deleteGbTargetsByBatch(batchId);
        return pollBatchMapper.deleteBatch(batchId);
    }
}
