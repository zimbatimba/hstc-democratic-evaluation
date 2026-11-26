package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollUser;
import com.ruoyi.poll.domain.vo.PollUserItem;

/**
 * 名册管理（M2，v3.1）
 */
public interface IPollUserService
{
    PollUser selectPollUserById(Long batchId, Long id);

    List<PollUserItem> selectPollUserList(PollUserItem query);

    List<String> selectUnitList(Long batchId);

    int insertPollUser(PollUser pollUser);

    int updatePollUser(PollUser pollUser);

    int updateStatus(Long batchId, Long id, String status);

    int deletePollUserByIds(Long batchId, Long[] ids);

    /** 导入：按 (batch_id, gh) upsert，返回新增/更新/失败摘要 */
    String importUsers(Long batchId, List<PollUser> list);
}
