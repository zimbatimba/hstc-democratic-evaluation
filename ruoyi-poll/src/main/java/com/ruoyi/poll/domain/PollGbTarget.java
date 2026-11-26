package com.ruoyi.poll.domain;

import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 干部测评对象 poll_gb_target（v3.1）
 * <p>
 * 与班子同构，多 gh（工号，同届唯一）和 zw（职务）。
 */
public class PollGbTarget extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long id;

    private Long batchId;

    /** 对象类型（非表字段，返回前端用） */
    private Integer targetType;

    /** 工号（同届唯一，跨届可重复） */
    @Excel(name = "工号")
    private String gh;

    /** 单位类型: 1-教学科研, 2-党政教辅 */
    @Excel(name = "单位类型", readConverterExp = "1=教学科研,2=党政教辅")
    private String deptType;

    /** 姓名 */
    @Excel(name = "姓名")
    private String mc;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 现任职务 */
    @Excel(name = "职务")
    private String zw;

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

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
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
