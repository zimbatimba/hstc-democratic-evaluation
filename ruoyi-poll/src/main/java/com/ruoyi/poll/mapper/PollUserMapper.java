package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollUser;
import com.ruoyi.poll.domain.vo.PollUserItem;

/**
 * 名册 Mapper（v3.1，对应 poll_user）
 */
@Mapper
public interface PollUserMapper
{
    /** 按代理键取一条（带届） */
    PollUser selectPollUserById(@Param("batchId") Long batchId, @Param("id") Long id);

    /** 按工号取一条（导入 upsert / 登录解析用） */
    PollUser selectPollUserByGh(@Param("batchId") Long batchId, @Param("gh") String gh);

    /** 名册列表：人员 + 班子/干部完成情况 */
    List<PollUserItem> selectPollUserList(PollUserItem query);

    /** 单位下拉：直接取人员表里出现过的单位 */
    List<String> selectUnitList(@Param("batchId") Long batchId);

    int insertPollUser(PollUser pollUser);

    int updatePollUser(PollUser pollUser);

    int updateStatus(@Param("batchId") Long batchId, @Param("id") Long id, @Param("status") String status);

    int deletePollUserByIds(@Param("batchId") Long batchId, @Param("ids") Long[] ids);

    /** 这批人在本届已提交的条数（两套域合计），删除前校验 */
    int countSubmittedByIds(@Param("batchId") Long batchId, @Param("ids") Long[] ids);
}
