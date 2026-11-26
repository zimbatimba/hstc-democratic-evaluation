package com.ruoyi.poll.domain.vo;

import java.util.Date;

/**
 * 测评对象统一出参（M3 双域收敛）
 * <p>
 * 班子没有 gh/zw，干部有；对前端只暴露这一个结构，字段为空即该域没有。
 * 这样上层 Service 不再需要 List&lt;?&gt; / Object 这种类型擦除。
 */
public class PollTargetRow
{
    private Long id;

    private Long batchId;

    /** 1-班子, 2-干部 */
    private Integer targetType;

    /** 1-教学科研, 2-党政教辅 */
    private String deptType;

    /** 班子名称 / 干部姓名 */
    private String mc;

    /** 所在单位 */
    private String szdw;

    /** 现任职务（仅干部） */
    private String zw;

    /** 工号（仅干部） */
    private String gh;

    private Integer sort;

    /** 0-启用, 1-停用 */
    private String status;

    private Date createTime;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public Integer getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Integer targetType)
    {
        this.targetType = targetType;
    }

    public String getDeptType()
    {
        return deptType;
    }

    public void setDeptType(String deptType)
    {
        this.deptType = deptType;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getZw()
    {
        return zw;
    }

    public void setZw(String zw)
    {
        this.zw = zw;
    }

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
    }

    public Integer getSort()
    {
        return sort;
    }

    public void setSort(Integer sort)
    {
        this.sort = sort;
    }

    public String getStatus()
    {
        return status;
    }

    public void setStatus(String status)
    {
        this.status = status;
    }

    public Date getCreateTime()
    {
        return createTime;
    }

    public void setCreateTime(Date createTime)
    {
        this.createTime = createTime;
    }
}