package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * 某对象的分项得票统计（M7）
 */
public class PollItemStatVo
{
    private Long taskId;

    private Long targetId;

    /** 对象名称 */
    private String mc;

    /** 有效答卷数（= 该对象结果行数，实时/快照口径一致） */
    private int forms;

    private List<Item> items = new ArrayList<>();

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public int getForms()
    {
        return forms;
    }

    public void setForms(int forms)
    {
        this.forms = forms;
    }

    public List<Item> getItems()
    {
        return items;
    }

    public void setItems(List<Item> items)
    {
        this.items = items;
    }

    /** 一个评价项 */
    public static class Item
    {
        /** item1..itemN */
        private String code;

        private String name;

        /** 该项有效票数（= 各等次之和） */
        private int votes;

        private List<Level> levels = new ArrayList<>();

        public String getCode()
        {
            return code;
        }

        public void setCode(String code)
        {
            this.code = code;
        }

        public String getName()
        {
            return name;
        }

        public void setName(String name)
        {
            this.name = name;
        }

        public int getVotes()
        {
            return votes;
        }

        public void setVotes(int votes)
        {
            this.votes = votes;
        }

        public List<Level> getLevels()
        {
            return levels;
        }

        public void setLevels(List<Level> levels)
        {
            this.levels = levels;
        }
    }

    /** 一个等次 A~E */
    public static class Level
    {
        private String level;

        private String name;

        private int votes;

        /** 占比 % */
        private BigDecimal rate;

        public String getLevel()
        {
            return level;
        }

        public void setLevel(String level)
        {
            this.level = level;
        }

        public String getName()
        {
            return name;
        }

        public void setName(String name)
        {
            this.name = name;
        }

        public int getVotes()
        {
            return votes;
        }

        public void setVotes(int votes)
        {
            this.votes = votes;
        }

        public BigDecimal getRate()
        {
            return rate;
        }

        public void setRate(BigDecimal rate)
        {
            this.rate = rate;
        }
    }
}