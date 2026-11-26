package com.ruoyi.poll.service.impl;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.poll.domain.SysUserSync;
import com.ruoyi.poll.domain.vo.PollAccountRow;
import com.ruoyi.poll.mapper.PollBatchMapper;
import com.ruoyi.poll.mapper.PollSyncMapper;
import com.ruoyi.poll.service.IPollSyncService;

/**
 * 账号同步（M9，P1）
 * <p>
 * 名册工号 → sys_user 账号：只建缺号、授 role 2（评议人）、写 sys_user_sync；
 * 不删除、不改已有账号；初始密码 admin123（正式环境应改随机 + CAS）。
 */
@Service
public class PollSyncServiceImpl implements IPollSyncService
{
    /** 评议人角色 */
    private static final long ROLE_EVALUATOR = 2L;

    /** 演示/联调初始密码 */
    private static final String INIT_PASSWORD = "admin123";

    @Autowired
    private PollSyncMapper pollSyncMapper;

    @Autowired
    private PollBatchMapper pollBatchMapper;

    @Override
    public List<PollAccountRow> selectPending(Long batchId)
    {
        requireBatch(batchId);
        return pollSyncMapper.selectPending(batchId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String run(Long batchId)
    {
        requireBatch(batchId);
        List<PollAccountRow> pending = pollSyncMapper.selectPending(batchId);
        if (pending.isEmpty())
        {
            return "没有待建号人员（名册工号都已有账号）";
        }

        String password = SecurityUtils.encryptPassword(INIT_PASSWORD);
        int created = 0;
        for (PollAccountRow row : pending)
        {
            int rows = pollSyncMapper.insertAccount(row.getGh(), row.getXm(), password);
            if (rows == 0)
            {
                continue;
            }
            Long userId = pollSyncMapper.selectUserIdByUserName(row.getGh());
            if (userId == null)
            {
                continue;
            }
            pollSyncMapper.insertUserRole(userId, ROLE_EVALUATOR);

            SysUserSync log = new SysUserSync();
            log.setUserName(row.getGh());
            log.setAction("CREATE");
            log.setSource("JOB");
            log.setAfterJson("{\"userName\":\"" + row.getGh() + "\",\"nickName\":\"" + row.getXm()
                    + "\",\"roleId\":" + ROLE_EVALUATOR + "}");
            log.setMessage("按名册预建账号");
            pollSyncMapper.insertSyncLog(log);
            created++;
        }
        int remain = pollSyncMapper.selectPending(batchId).size();
        return "本次新建 " + created + " 个账号，剩余 " + remain + " 个待建";
    }

    @Override
    public List<SysUserSync> selectLog(SysUserSync query)
    {
        return pollSyncMapper.selectSyncLog(query);
    }

    private void requireBatch(Long batchId)
    {
        if (batchId == null)
        {
            throw new ServiceException("请先选择届");
        }
        if (pollBatchMapper.selectPollBatchById(batchId) == null)
        {
            throw new ServiceException("届不存在");
        }
    }
}
