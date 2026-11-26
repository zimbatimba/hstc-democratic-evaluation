package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.SysUserSync;
import com.ruoyi.poll.domain.vo.PollAccountRow;

/**
 * 账号同步（M9）：名册 → sys_user，写 sys_user_sync
 */
@Mapper
public interface PollSyncMapper
{
    /** 本届名册里还没有对应登录账号的人 */
    List<PollAccountRow> selectPending(@Param("batchId") Long batchId);

    /** 建号（user_name 已存在时影响 0 行，幂等） */
    int insertAccount(@Param("gh") String gh, @Param("nickName") String nickName,
            @Param("password") String password);

    Long selectUserIdByUserName(@Param("gh") String gh);

    int insertUserRole(@Param("userId") Long userId, @Param("roleId") Long roleId);

    int insertSyncLog(SysUserSync log);

    List<SysUserSync> selectSyncLog(SysUserSync query);
}
