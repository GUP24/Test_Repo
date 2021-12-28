Create Procedure stage.ResubmitJob (@intEmployersID int, @intJobsId Int)

As Begin

Declare @RunDate VarChar(11)
Select @RunDate = Case Value
	When '2019-01-08' Then '2019-01-09'
	When '2019-01-09' Then '2019-01-10'
	When '2019-01-10' Then '2019-01-11'
	When '2019-01-11' Then '2019-01-12'
	When '2019-01-12' Then '2019-01-13'
	When '2019-01-13' Then '2019-01-14'
	When '2019-01-14' Then '2019-01-15'
	When '2019-01-15' Then '2019-01-16'
	When '2019-01-16' Then '2019-01-17'
	When '2019-01-17' Then '2019-01-18'
	When '2019-01-18' Then '2019-01-19'
	When '2019-01-19' Then '2019-01-20'
	When '2019-01-20' Then '2019-01-21'
	When '2019-01-21' Then '2019-01-22'
	When '2019-01-22' Then '2019-01-23'
	When '2019-01-23' Then '2019-01-24'
	When '2019-01-24' Then '2019-01-25'
	When '2019-01-25' Then '2019-01-26'
	When '2019-01-26' Then '2019-01-27'
	When '2019-01-27' Then '2019-01-28'
	When '2019-01-28' Then Null
End
From mapJobsRegistry Where mapJobsId = @intJobsId And KeyValue = 'JobRunDate'

	Update mapJobsRegistry
		Set Value = @RunDate
	From mapJobsRegistry
	Where mapJobsId = @intJobsId And KeyValue = 'JobRunDate'

If @RunDate Is Not Null
Begin
	Insert Into mapJobsQueue (mapEmployersID,mapJobsID,ScheduledDate,ScheduledTime,mapJobsFrequencyTypeID,Status,ReSchedule,TablesID,AuditLogonID)
	Values (@intEmployersID,@intJobsId,convert(varchar,getdate(),101),convert(varchar(5),dateadd(mi,1,getdate()),108),10,10,0,0,'Mapper')
End

End

go
dba.stagetodbo
go
