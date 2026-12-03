package com.ruoyi.poll.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.config.PollDataCenterProperties;
import com.ruoyi.poll.domain.PollTeacherInfo;
import com.ruoyi.poll.mapper.PollTeacherMapper;
import com.ruoyi.poll.service.impl.PollTeacherSyncServiceImpl;

/**
 * 教师信息按需同步：开关、清洗去重、空结果三个边界。
 */
@ExtendWith(MockitoExtension.class)
class PollTeacherSyncServiceImplTest
{
    @Mock
    private PollDataCenterProperties properties;

    @Mock
    private IPollDataCenterClient dataCenterClient;

    @Mock
    private PollTeacherMapper pollTeacherMapper;

    @InjectMocks
    private PollTeacherSyncServiceImpl service;

    @Test
    void syncRejectsWhenSwitchIsOff()
    {
        when(properties.isEnabled()).thenReturn(false);

        assertThatThrownBy(() -> service.syncTeachers())
                .isInstanceOf(ServiceException.class)
                .hasMessageContaining("未启用");

        verifyNoInteractions(dataCenterClient, pollTeacherMapper);
    }

    @Test
    void syncCleansAndDedupesBeforeUpsert()
    {
        when(properties.isEnabled()).thenReturn(true);
        PollTeacherInfo first = teacher(" 1001 ", "张三", "计算机学院", "0");
        PollTeacherInfo duplicate = teacher("1001", "张三丰", "计算机学院", "1");
        PollTeacherInfo blankGh = teacher("  ", "李四", null, null);
        PollTeacherInfo blankName = teacher("1002", "  ", "数学学院", null);
        when(dataCenterClient.fetchTeachers()).thenReturn(Arrays.asList(first, duplicate, blankGh, blankName));
        when(pollTeacherMapper.upsertBatch(anyList())).thenReturn(1);

        int count = service.syncTeachers();

        assertThat(count).isEqualTo(1);
        @SuppressWarnings("unchecked")
        ArgumentCaptor<List<PollTeacherInfo>> captor = ArgumentCaptor.forClass(List.class);
        verify(pollTeacherMapper).upsertBatch(captor.capture());
        List<PollTeacherInfo> written = captor.getValue();
        assertThat(written).hasSize(1);
        PollTeacherInfo row = written.get(0);
        assertThat(row.getGh()).isEqualTo("1001");
        assertThat(row.getXm()).isEqualTo("张三丰");
        assertThat(row.getStatus()).isEqualTo("1");
        assertThat(row.getLastSyncTime()).isNotNull();
    }

    @Test
    void syncWritesNothingWhenNoValidRow()
    {
        when(properties.isEnabled()).thenReturn(true);
        when(dataCenterClient.fetchTeachers()).thenReturn(Collections.emptyList());

        assertThat(service.syncTeachers()).isZero();

        verifyNoInteractions(pollTeacherMapper);
    }

    private PollTeacherInfo teacher(String gh, String xm, String szdw, String status)
    {
        PollTeacherInfo info = new PollTeacherInfo();
        info.setGh(gh);
        info.setXm(xm);
        info.setSzdw(szdw);
        info.setStatus(status);
        return info;
    }
}
