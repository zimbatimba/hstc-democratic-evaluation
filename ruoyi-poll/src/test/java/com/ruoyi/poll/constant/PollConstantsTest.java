package com.ruoyi.poll.constant;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollItem;

/**
 * 业务常量单元测试（不依赖数据库）
 */
class PollConstantsTest
{
    @Test
    @DisplayName("评价项：班子 10 项、干部 5 项")
    void itemsCount()
    {
        assertThat(PollConstants.itemsOf(TargetType.BZ)).hasSize(10);
        assertThat(PollConstants.itemsOf(TargetType.GB)).hasSize(5);
        assertThat(PollConstants.itemsOf(1L)).hasSize(10);
        assertThat(PollConstants.itemsOf(2L)).hasSize(5);
    }

    @Test
    @DisplayName("评价项编码从 item1 连续编号")
    void itemsCode()
    {
        var items = PollConstants.itemsOf(TargetType.BZ);
        for (int i = 0; i < items.size(); i++)
        {
            PollItem item = items.get(i);
            assertThat(item.getCode()).isEqualTo("item" + (i + 1));
            assertThat(item.getName()).isNotBlank();
        }
    }

    @Test
    @DisplayName("等次折算分：A=1.0 … E=0.2，非法为 0")
    void scoreMap()
    {
        assertThat(PollConstants.scoreOf("A")).isEqualByComparingTo("1.0");
        assertThat(PollConstants.scoreOf("C")).isEqualByComparingTo("0.6");
        assertThat(PollConstants.scoreOf("E")).isEqualByComparingTo("0.2");
        assertThat(PollConstants.scoreOf("Z")).isEqualByComparingTo("0");
        assertThat(PollConstants.scoreMap()).hasSize(5);
        assertThat(PollConstants.levelMap()).hasSize(5);
    }

    @Test
    @DisplayName("身份文案")
    void identityName()
    {
        assertThat(PollConstants.identityName("LEADER")).isEqualTo("学校领导评价");
        assertThat(PollConstants.identityName("MID")).isEqualTo("中层干部评价");
        assertThat(PollConstants.identityName("BEN")).isEqualTo("本单位评价");
    }

    @Test
    @DisplayName("对象类型：1=班子 2=干部，非法为 null")
    void targetType()
    {
        assertThat(TargetType.fromCode(1)).isEqualTo(TargetType.BZ);
        assertThat(TargetType.fromCode(2)).isEqualTo(TargetType.GB);
        assertThat(TargetType.fromCode(9)).isNull();
        assertThat(TargetType.fromCode(null)).isNull();
    }
}
