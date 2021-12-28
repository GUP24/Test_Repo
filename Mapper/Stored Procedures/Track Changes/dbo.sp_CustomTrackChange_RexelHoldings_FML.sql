Create Procedure stage.sp_CustomTrackChange_RexelHoldings_FML
	(
		@intClientID as int,
		@intJobID as int,
		@intJobRunLogID as int,
		@intTestMode as int,
		@intAuditMode as int,
		@intTrackChanges as int
	)

As Begin

	/******************************************************************
	Purpose : Custom Track Changing Logic

	Returns : None

	Authors : Larry Huse 10/9/17 - QC #207667

	Notes:

	*******************************************************************/


	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	Declare @runDate DATETIME
	Declare @varSPName varchar(200)
	Declare @varMessage varchar(200)
	Declare @iRowCount INT
	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 20038
	Set @intJobID = 5120
	Set @intJobRunLogID = -1
	Set @intTestMode = 0
	Set @intAuditMode = 0
	Set @intTrackChanges = 1
	*/


	Begin Try

		Set @varStoredProc = object_name(@@procid)

		create table #ArchiveData
		(
			EventID		varchar(255),
			EmployeeID	varchar(255),
			BeginDate	varchar(255),
			OpenLeaveIndicatorCode varchar(255),
			RTWDate		varchar(255),
			RFLShortDescription varchar(255),
			LastWorkDate varchar(255)
		)

		insert into #ArchiveData
		select Field8 as EventID,
			Field6 as EmployeeID,
			Field17 as BeginDate,
			Field61 as OpenLeaveIndicatorCode,
			Field62 as RTWDate,
			Field63 as RFLShortDescription,
			Field64 as LastWorkDate
		from archiveDataIOGenericFMLA
		where mapjobid = @intJobID
		and mapErrorCode is null


		/******************************************************************
		Set mapErrorCode = 70 for newborn / paternity records where there existed a pregnancy-related leave for the same event id
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 70 for newborn / paternity records where there existed a pregnancy-related leave for the same employee id'

		;with cte as 
		(
			select EmployeeID, LastWorkDate
			from #ArchiveData
			where RFLShortDescription = 'PREGNANCY-RELATED'
		)

		update DataIOGenericFMLA
		set mapErrorCode = 70
		from DataIOGenericFMLA
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and Field63 = 'NEWBORN/PATERNITY'
			and exists (select *
							from cte
							where DataIOGenericFMLA.Field6 = cte.EmployeeID
								and convert(datetime,isnull(DataIOGenericFMLA.Field64,'19000101')) = convert(datetime,isnull(cte.LastWorkDate,'19000101')))

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



		
		/******************************************************************
		Set mapErrorCode = 75 where leave is reopened and begin date < RTW date of archived record 
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 75 where leave is reopened and begin date < RTW date of archived record'

		;with cte as 
		(
			select EventID,
				BeginDate,
				OpenLeaveIndicatorCode,
				RTWDate
			from #ArchiveData
			where OpenLeaveIndicatorCode = 'C'
			
		)


		update DataIOGenericFMLA
		set mapErrorCode = 75
		from DataIOGenericFMLA
			inner join cte
				on DataIOGenericFMLA.Field8 = cte.EventID
					and convert(datetime,DataIOGenericFMLA.Field17) < convert(datetime,isnull(cte.RTWDate,'19000101'))
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and DataIOGenericFMLA.Field61 = 'O'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	
		/******************************************************************
		Set mapErrorCode = 80 where leave is reopened and previous record did not have a RTW date
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 80 where leave is reopened and previous record did not have a RTW date'

		;with cte as 
		(
			select EventID,
				BeginDate,
				OpenLeaveIndicatorCode,
				RTWDate
			from #ArchiveData
			where OpenLeaveIndicatorCode = 'C'
			
		)


		update DataIOGenericFMLA
		set mapErrorCode = 80
		from DataIOGenericFMLA
			inner join cte
				on DataIOGenericFMLA.Field8 = cte.EventID
					and convert(datetime,isnull(cte.RTWDate,'19000101')) = '19000101'
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and DataIOGenericFMLA.Field61 = 'O'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		Set mapErrorCode = 85 where leave is reopened and begin date <= BeginDate of prior record
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 85 where leave is reopened and begin date <= BeginDate of prior record'

		
		;with cte as 
		(
			select EventID,
				BeginDate,
				OpenLeaveIndicatorCode,
				RTWDate
			from #ArchiveData
			where OpenLeaveIndicatorCode = 'C'
			
		)

		update DataIOGenericFMLA
		set mapErrorCode = 85
		from DataIOGenericFMLA
			inner join cte
				on DataIOGenericFMLA.Field8 = cte.EventID
					and convert(datetime,DataIOGenericFMLA.Field17) <= convert(datetime,isnull(cte.BeginDate,'19000101'))
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and DataIOGenericFMLA.Field61 = 'O'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



		/******************************************************************
		Set mapErrorCode = 90 for open records where begin date is not the minimum begin date for that event id
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 90 for open records where begin date is not the minimum begin date for that event id'

		;with cte as 
		(
			select Field8 as EventID,
				Field60 as PeriodID,
				KeyField2 as BeginDate,
				min(convert(datetime,KeyField2)) over (partition by Field8) as MinimumBeginDate
			from DataIOGenericFMLA
			where mapjobid = @intJobID
			and mapErrorCode is null
			and Field61 = 'O'

		)

		update DataIOGenericFMLA
		set mapErrorCode = 90
		from DataIOGenericFMLA
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and not exists (select *
							from cte
							where DataIOGenericFMLA.Field8 = cte.EventID
							and DataIOGenericFMLA.Field60 = cte.PeriodID
							and cte.BeginDate = cte.MinimumBeginDate)

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 95 for close records
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 95 for close records'

		update DataIOGenericFMLA
		set mapErrorCode = 95
		from DataIOGenericFMLA
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'
			and Field61 = 'C'


		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 65 for PER Records that are not isolated by EventID & PeriodID
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 65 for PER Records that are not isolated by EventID & PeriodID'


		;with cteAllRecords as
		(
				select Field8 as EventID,
					Field60 as PeriodID,
					Field23 as ADPReason
		from DataIOGenericFMLA
		where mapJobID = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'

		),
		ctePerRecords as
		(
			select EventID,
				PeriodID,
				ADPReason
			from cteAllRecords
			where ADPReason = 'PER'
		),
		cteRecordsToError as
		(
			select ctePerRecords.EventID,
				ctePerRecords.PeriodID,
				ctePerRecords.ADPReason
			from ctePerRecords
				inner join cteAllRecords
					on ctePerRecords.EventID = cteAllRecords.EventID
						and ctePerRecords.PeriodID = cteAllRecords.PeriodID
						and ctePerRecords.ADPReason != cteAllRecords.ADPReason
		)


		update DataIOGenericFMLA
		set mapErrorCode = 65
		from DataIOGenericFMLA
			inner join cteRecordsToError
				on Field8 = cteRecordsToError.EventID
					and Field60 = cteRecordsToError.PeriodID
					and Field23 = cteRecordsToError.ADPReason
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 'D'


		declare @RecordCount int 

		select @RecordCount = count(*)
		from dataiogenericfmla
		where mapjobid = @intJobID
		and mapErrorCode is null
		and mapActionCode is not null
		and mapRecordType = 'd'


		update DataIOGenericFMLA
		set Field2 = @RecordCount
		from DataIOGenericFMLA
		where mapjobid = @intJobID
			and mapErrorCode is null
			and mapRecordType = 't'

		drop table #ArchiveData

	End Try

	Begin Catch

		--Get the SP Name from the SysObjects Table
		Select @varSPName = Name From SysObjects Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor *************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


		RaisError(@varMessage, 16, 1)

	End Catch
End
Go

Exec dba.StageToDBO
Go

