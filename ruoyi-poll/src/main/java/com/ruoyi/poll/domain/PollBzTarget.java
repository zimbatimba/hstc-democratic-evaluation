package com.ruoyi.poll.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 班子测评对象 poll_bz_target（v3.1）
 * <p>
 * 班子没有工号，也没有单位编码；每届一行，唯一身份是自增 id。
 */
public class PollBzTarget extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long id;

    private Long batchId;

    /** 对象类型（非表字段，返回前端用） */
    private Integer targetType;

    /** 单位类型: 1-教学科研, 2-党政教辅 */
    @Excel(name = "单位类型", readConverterExp = "1=教学科研,2=党政教辅")
    private String deptType;

    /** 班子名称（同届唯一） */
    @Excel(name = "名称")
    private String mc;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 展示顺序 */
    @Excel(name = "排序")
    private Integer sort;

    /** 状态: 0-启用, 1-停用 */
    @Excel(name = "状态", readConverterExp = "0=启用,1=停用")
    private String status;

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
}
