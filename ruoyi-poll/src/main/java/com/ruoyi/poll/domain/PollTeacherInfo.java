package com.ruoyi.poll.domain;

import java.io.Serializable;
import java.util.Date;

/**
 * 教师信息（poll_teacher）
 * <p>
 * 数据中心 api“数据 api”按需同步的本地主数据，跨届，不随 batch_id 变化。
 * 字段口径：工号即登录账号（sys_user.user_name），所在单位与名册 poll_user.szdw 对齐。
 */
public class PollTeacherInfo implements Serializable
{
    private static final long serialVersionUID = 1L;

    /** 主键 */
    private Long id;

    /** 工号（唯一） */
    private String gh;

    /** 姓名 */
    private String xm;

    /** 所在单位 */
    private String szdw;

    /** 在职状态（0 在职 / 1 离职） */
    private String status;

    /** 最近一次同步时间 */
    private Date lastSyncTime;

    /** 创建时间 */
    private Date createTime;

    /** 更新时间 */
    private Date updateTime;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
    }

    public String getXm()
    {
        return xm;
    }

    public void setXm(String xm)
    {
        this.xm = xm;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getStatus()
    {
        return status;
    }

    public void setStatus(String status)
    {
        this.status = status;
    }

    public Date getLastSyncTime()
    {
        return lastSyncTime;
    }

    public void setLastSyncTime(Date lastSyncTime)
    {
        this.lastSyncTime = lastSyncTime;
    }

    public Date getCreateTime()
    {
        return createTime;
    }

    public void setCreateTime(Date createTime)
    {
        this.createTime = createTime;
    }

    public Date getUpdateTime()
    {
        return updateTime;
    }

    public void setUpdateTime(Date updateTime)
    {
        this.updateTime = updateTime;
    }
}
