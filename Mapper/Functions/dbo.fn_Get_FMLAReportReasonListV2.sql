create function stage.fn_Get_FMLAReportReasonListV2 (@intJobID int)
	returns @ReportReasonList Table (
		 EventId Int,
		 PeriodId Int,
		 ReportReason VarChar(30),
		 Priority Int)

 as

 begin

		Insert Into @ReportReasonList
		Select Distinct
		 AH.EventID,
		 AH.PeriodID,
		 Case 
			 When AH.LeaveActionID = 1  then 'New Leave'
			 When AH.LeaveActionID = 3 and PeriodId is null then 'Leave Status'
			 When AH.LeaveActionID = 3 and PeriodId is not null then 'New Status'
			 When AH.LeaveActionID = 4  then 'New Period'
			 When AH.LeaveActionID = 5  then 'Status Reason'
			 When AH.LeaveActionID = 6 and PeriodId is null then 'Last Day Worked'
			 When AH.LeaveActionID = 6 and PeriodId is not null then 'Period Date' 
			 When AH.LeaveActionID = 7 then 'Status' 
			 When AH.LeaveActionID = 9 then 'New Int Abs' 
			 When AH.LeaveActionID = 10 then 'RTW Date' 
			 When AH.LeaveActionID = 13 then 'Fit for Duty' 
			 else Null 
			end as ReportReason, 
		 Case 
			 When AH.LeaveActionID = 1  then 1
			 When AH.LeaveActionID = 3 and PeriodId is null then 2
			 When AH.LeaveActionID = 3 and PeriodId is not null then 2
			 When AH.LeaveActionID = 4  then 1
			 When AH.LeaveActionID = 5  then 3
			 When AH.LeaveActionID = 6 and PeriodId is null then 4
			 When AH.LeaveActionID = 6 and PeriodId is not null then 5
			 When AH.LeaveActionID = 7 then 6
			 When AH.LeaveActionID = 9 then 6
			 When AH.LeaveActionID = 10 then 6
			 When AH.LeaveActionID = 13 then 8
			 else 10 
		end as Priority 
		From DataIOFMLActionHistory AH
		Where AH.mapJobID = @intJobID
		and AH.LeaveActionID Not in (11,14)

	return

end

go

dba.UDFStageToDbo 
go
