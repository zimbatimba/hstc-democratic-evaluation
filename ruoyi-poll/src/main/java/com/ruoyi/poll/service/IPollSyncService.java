package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.SysUserSync;
import com.ruoyi.poll.domain.vo.PollAccountRow;

/**
 * 账号同步（M9，P1：手动预建 + 留痕；CAS 后置）
 */
public interface IPollSyncService
{
    /** 本届名册里还没有登录账号的人 */
    List<PollAccountRow> selectPending(Long batchId);

    /** 批量建号：只建缺号，授评议人角色，写 sys_user_sync */
    String run(Long batchId);

    List<SysUserSync> selectLog(SysUserSync query);
}
