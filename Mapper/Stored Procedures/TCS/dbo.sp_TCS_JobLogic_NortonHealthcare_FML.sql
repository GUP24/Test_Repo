Create Procedure stage.sp_TCS_JobLogic_NortonHealthcare_FML
						(
							@intClientID		as int,
							@intJobID		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for Norton Healthcare 

Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Richard Collins		31-Jan-2014

History	:	

Notes	:	New Feed QC #188782

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varStoredProc				varchar(200)
Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)  
Declare @dteRunDate				DateTime
Declare @dteReportingPeriodStart		DateTime
Declare @dteReportingPeriodEnd			DateTime
Declare @key					varchar(30)  

DECLARE @intCountOfDetailRecords 		int

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22056
	SET	@intJobID 		= 3336
	SET	@intJobRunLogID		= -1
	SET	@intTestMode 		= 1
	SET	@intAuditMode		= 0
	SET	@intTrackChanges	= 0
*/


Set @varStoredProc	= 'sp_TCS_JobLogic_NortonHealthcare_FML'	

/******************************************************************
  Set Run Date
*******************************************************************/	
Set @varLogMsg = 'Set Run Date'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'JobRunDate',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @dteRunDate = GetDate()
End
Else
Begin
	Set @dteRunDate = Convert (DateTime, @vcRegValue)
End

SET @vcRegValue = NULL

/*
   Set Reporting Period Start/End
   to be 30 days in the past from run date
*/
SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate)                                                    
SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd)  

SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0   
Begin  
	Set @intError = 1  
	Goto ERRORHANDLER  
End



/*******************************************************************************
  
  select Lv.PeriodTypeCode, Lv.BeginDate, Ev.*, Lv.*, LPS.*
  FROM DataIOFMLEvent Ev
  INNER JOIN DataIOFMLLeave Lv
  	ON 	Lv.mapJobID		= Ev.mapJobID
  	And 	Lv.EventID 		= Ev.EventID
  INNER JOIN DataIOFMLLeaveProtectionStatus Lps
  	ON	Lps.EventID = Lv.EventID
  	AND Lps.PeriodID = Lv.PeriodID
  WHERE Ev.mapJobID = 3336
  --and Ev.EmployeePartyID = 962903
AND Lps.ProtectionStatusDescription = 'Approved'
  AND Ev.OpenLeaveIndicatorCode = 'O'
AND Lv.PeriodTypeCode = 'FULL'

WHERE 	Ev.mapJobID = @intJobID
AND 	Lps.ProtectionStatusDescription = 'Approved'
AND 	Ev.OpenLeaveIndicatorCode = 'O'
AND 	Lv.PeriodTypeCode = 'FULL'

  -- Full approved Leave - need to save EventID and PeriodID from Leave table as composite key
  -- to identify when a New Full Approved Leave is present (double check with Michelle)

FROM DataIOFMLEvent Ev
INNER JOIN DataIOFMLEmployee Emp
	On	Emp.mapJobID 		= Ev.mapJobID
	And	Emp.PartyID 		= Ev.EmployeePartyID
INNER JOIN DataIOFMLLeave Lv
	ON 	Lv.mapJobID		= Ev.mapJobID
	And 	Lv.EventID 		= Ev.EventID
INNER JOIN tcsIndividualInfo Ind
	ON 	Ind.mapJobID 		= Ev.mapJobID
	AND 	Ind.TaxpayerID 		= Emp.TaxPayerID
INNER JOIN DataIOFMLLeaveProtectionStatus Lps
  	ON	Lps.EventID 		= Lv.EventID
  	AND 	Lps.PeriodID 		= Lv.PeriodID	
	
  DataIOFMLEvent,Ev;DataIOFMLEmployee,Emp;DataIOFMLLeave,Lv;tcsIndividualInfo,Ind;DataIOFMLLeaveProtectionStatus,Lps
WHERE 	Ev.mapJobID = @intJobID
AND 	Lps.ProtectionStatusDescription = 'Approved'
AND 	Ev.OpenLeaveIndicatorCode = 'O'
AND 	Lv.PeriodTypeCode = 'FULL'
AND 	Lv.PeriodID =
	(
	  	SELECT MAX(PeriodID)
	  	FROM DataIOFMLLeave
	  	WHERE 	EventID	 = Ev.EventID
	  	AND 	mapJobID = Ev.mapJobID
	)
*******************************************************************************/  



/******************************************************************  
  Cancer Treatment Centers FML Leave Event Details (LED)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Event Detail (LED) Record Mapping'   

Select @key = 'LED'

INSERT INTO DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- D				(Field1)
	Field2,								-- SSN				(Field2)
	Field3,								-- Gender			(Field3)
	Field4,								-- DOB				(Field4)
	Field5,								-- Leave Number 		(Field5)
	Field6,								-- Service Number		(Field6)
	Field7,								-- Rev Number 			(Field7)
	Field8,								-- Short Description		(Field8)
	Field9,								-- Status Reason		(Field9)				
	Field10,							-- Hours Last 12 months		(Field10)
	Field11,							-- Return-to-work Date 		(Field11)
	Field12,							-- Return-to-work Date Type	(Field12)
	Field13,							-- Approved By 			(Field13)
	Field14,							-- Last Worked Date 		(Field14)
	Field15,							-- Start Date 			(Field15)
	Field16,							-- End Date			(Field16)
	Field17,							-- Intake Comp.			(Field17)
	Field18,							-- Sick Acc. Indicator 		(Field18)
	Field19,							-- Request Date 		(Field19)
	Field20,							-- Status 			(Field20)
	Field21,							-- Close Reason			(Field21)
	Field22								-- Record Date 			(Field22)
	)
SELECT DISTINCT
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	Emp.TaxPayerID,							-- KeyField1  
	Ev.EventID,							-- KeyField2  
	@key,								-- KeyField3
	'D',								-- D 				(Field1)
	RTRIM(Emp.TaxPayerID),						-- SSN 				(Field2)
	CONVERT(VARCHAR(10),CAST(Emp.DateOfBirth AS DATETIME),101),	-- DOB 				(Field3)
	Emp.Gender,							-- Gender 			(Field4)
	RIGHT('0000000000' + RTRIM(Ev.EventID), 10),			-- Leave Number 		(Field5)
	RIGHT('000000' + RTRIM(Ev.ServiceAgreementID), 6),		-- Service Number		(Field6)
	'',								-- Rev Number			(Field7)
	Rfl.CategoryDescription,					-- Short Description 		(Field8)
	/*CASE Ev.ClosedReasonCode                                  	
	  WHEN 'HIST' THEN 'HISTORIC'                                  
	  WHEN 'ER' THEN 'SETUP IN ERROR'                                  
	  WHEN 'RTW' THEN 'RETURN TO WORK'                                  
	  WHEN 'OTHER' THEN 'OTHER'                                  
	  WHEN 'CANC' THEN 'EMPLOYEE CANCELLED'                                  
	  WHEN 'DEN' THEN 'DENIAL'                                  
	  WHEN 'EXH' THEN 'EXHAUSTION'                                  
	  WHEN 'TERM' THEN 'EMPLOYEE TERMINATION'                                  
	  WHEN 'ERROR' THEN 'SETUP IN ERROR'                         
	  WHEN 'DEATH' THEN 'EMPLOYEE''S DEATH'                                  
	  WHEN 'WC' THEN 'WC NO TIME LOST'                                  
	  WHEN 'LTD' THEN 'LEAVE TO LTD'                                
	  WHEN 'NOINT' THEN 'NO INT TIME REPORTED'                                   
 	END,*/
 	Ev.ClosedReasonCode,						-- Status Reason 		(Field9)
	ISNULL(Ev.HoursLast12MonthsQuantity,'0'),			-- Hours Last 12 months 	(Field10)
	CONVERT(VARCHAR(10),CAST(Ev.RTWDate AS DATETIME),101),		-- Return-to-work Date 		(Field11)
	/*CASE Ev.RTWDateTypeCode                                      
 		WHEN 'P' THEN 'PROJECTED'                                      
 		WHEN 'C' THEN 'CONFIRMED'                                 
 		WHEN 'V' THEN 'VERIFIED'                                     
 	END,*/
 	Ev.RTWDateTypeCode,						-- Return-to-work Date Type 	(Field12)
	Ev.LeaveApproverName,						-- Approved By 			(Field13)
	CONVERT(VARCHAR(10),CAST(Ev.LastWorkDate AS DATETIME),101),	-- Last Worked Date		(Field14)
	CONVERT(VARCHAR(10),CAST(Ev.BeginDate AS DATETIME),101), 	-- Start Date 			(Field15)
	CASE Ev.OpenLeaveIndicatorCode                                        
 		WHEN 'O' THEN '12/31/3000'                                        
 	ELSE CONVERT(VARCHAR(10),CAST(Ev.EndDate AS DATETIME),101)                                         
 	END,								-- End Date 			(Field16)
	REPLACE(CONVERT(VARCHAR(20),Ev.IntakeCompleteTimestamp,102),'.','-') + '-' + REPLACE(CONVERT(VARCHAR(20),Ev.IntakeCompleteTimestamp,14),':','.')+'000',     -- Intake Comp. 		(Field17)
	Ev.SicknessAccidentIndicatorCode,				-- Sick Acc. Indicator 		(Field18)
	CONVERT(VARCHAR(10),CAST(Ev.RequestDate AS DATETIME),101),	-- Request Date 		(Field19)
	/*CASE Ev.OpenLeaveIndicatorCode                                      
 		WHEN 'C' THEN 'CLOSED'                                      
 		WHEN 'O' THEN 'OPEN'                                
 	END,*/
 	Ev.OpenLeaveIndicatorCode,					-- Status 			(Field20)
	Ev.ClosedReasonCode,						-- Close Reason 		(Field21)
	CONVERT(VARCHAR(10),CAST(Ev.CreateDate AS DATETIME),101)	-- Record Date 			(Field22)
	
FROM DataIOFMLEvent Ev
INNER JOIN DataIOFMLEmployee Emp
	On	Emp.mapJobID 		= Ev.mapJobID
	And 	Emp.PartyID 		= Ev.EmployeePartyID
LEFT JOIN DataIOFMLRefReasonForLeave Rfl
	ON 	Rfl.ID 			= Ev.ReasonForLeaveID 
	AND 	Rfl.mapJobID		= @intJobID  
WHERE	Emp.mapJobID = @intJobID


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************  
  Cancer Treatment Centers FML Leave Event Detail Count
*******************************************************************/
Set @varLogMsg = 'Leave Event Detail (LED) Record Count'   

SELECT 	@intCountOfDetailRecords = COUNT(*)
FROM 	DataIOGenericFMLA DO
WHERE 	DO.mapJobID = @intJobID
AND 	DO.mapRecordType = 'LED'
AND	DO.mapErrorCode IS NULL

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intCountOfDetailRecords As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************  
  Cancer Treatment Centers FML Leave Event Trailer (LET)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Event Trailer (LET) Record Mapping'   

Select @key = 'LET'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- Record Type			(Field1)
	Field2,								-- Start Date			(Field2)
	Field3,								-- End Date			(Field3)
	Field4								-- Record Count			(Field4)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	'LET',								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	@key,								-- KeyField1  
	@key,								-- KeyField2  
	@key,								-- KeyField3
	'T',								-- Record Type 			(Field1)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodStart AS DATETIME),101), -- Start Date 		(Field2)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodEnd AS DATETIME),101),   -- End Date		(Field3)
	@intCountOfDetailRecords					-- Count of Detail Records 	(Field4)
	

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*******************************************************************************
  
  
  FILE #2 - Leave Periods
  
  
*******************************************************************************/  



/******************************************************************  
  Cancer Treatment Centers FML Leave Period Details (LPD)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Event Detail (LPD) Record Mapping'   

Select @key = 'LPD'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- D			(Field1)
	Field2,								-- SSN			(Field2)
	Field3,								-- Leave Number		(Field3)
	Field4,								-- Leave Period		(Field4)
	Field5,								-- Leave Type		(Field5)
	Field6,								-- Start Date		(Field6)
	Field7,								-- End Date		(Field7)
	Field8,								-- Avg Hours Worked	(Field8)	
	Field9,								-- Reduced hours worked	(Field9)
	Field10,							-- Days Worked		(Field10)
	Field11,							-- Hours Worked		(Field11)
	Field12,							-- Status		(Field12)
	Field13								-- Status Date		(Field13)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	Emp.TaxPayerID,							-- KeyField1  
	Ev.EventID,							-- KeyField2  
	Lv.PeriodID,							-- KeyField3
	'D',								-- D 			(Field1)
	RTRIM(Emp.TaxPayerID),						-- SSN 			(Field2)
	RIGHT('0000000000' + RTRIM(Lv.EventID), 10),			-- Leave Number		(Field3)
	RIGHT('0000000000' + RTRIM(Lv.PeriodID), 10),			-- Leave Period		(Field4)
	Lv.PeriodTypeCode,						-- Leave Type		(Field5)
	REPLACE(Convert (VarChar(10),Lv.BeginDate, 101),'-','/'),	-- Start Date		(Field6)
	REPLACE(Convert (VarChar(10),Lv.EndDate, 101),'-','/'),		-- End Date		(Field7)
	RIGHT('0000000000' + RTRIM(CAST(ROUND(Wc.AverageHoursWorkedPerWeekQuantity,0) AS DECIMAL(10,0))), 10),	-- Avg hours worked	(Field8)
	RIGHT('0000000000' + RTRIM(CAST(ISNULL(ROUND(Lv.HoursPerWeekScheduledOffQuantity,0),'0000000000') AS DECIMAL(10,0))), 10), -- Reduced hours worked (Field9)
	RIGHT('00' + RTRIM(CAST(ROUND(Wc.AverageDaysWorkedPerWeekQuantity,0) AS DECIMAL(10,0))), 2),		-- Days worked	 	(Field10)
	RIGHT('000' + RTRIM(CAST((Wc.AverageHoursWorkedPerWeekQuantity/Wc.AverageDaysWorkedPerWeekQuantity) AS DECIMAL(10,0))), 3), -- Hours worked		(Field11)
	Lv.CurrentStatus,						-- Status		(Field12)
	(
		SELECT 	CONVERT(VARCHAR(10),MAX(UpdateDate),101)
		FROM 	DataIOFMLLeaveProtectionStatus 
		WHERE 	mapjobid=@intJobID 
		AND	EventID=Lv.EventID 
		AND 	PeriodID=Lv.PeriodID               
	)								-- Status Date		(Field13)
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Emp.mapJobID 		= Ev.mapJobID
	And	Emp.PartyID 		= Ev.EmployeePartyID
Inner Join DataIOFMLLeave Lv
	ON 	Lv.mapJobID		= Ev.mapJobID
	And 	Lv.EventID 		= Ev.EventID
Left Join DataIOFMLEventWorkSchedule Wc
	On	Wc.mapJobID 		= Ev.mapJobID
	AND 	Wc.EventID 		= Ev.EventID
	AND 	Wc.WorkScheduleID 	= Lv.WorkScheduleID	
Where	Emp.mapJobID = @intJobID


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************  
  Cancer Treatment Centers FML Leave Period Detail Count
*******************************************************************/
Set @varLogMsg = 'Leave Period Detail (LPD) Record Count'   

SELECT 	@intCountOfDetailRecords = COUNT(*)
FROM 	DataIOGenericFMLA DO
WHERE 	DO.mapJobID = @intJobID
AND 	DO.mapRecordType = 'LPD'
AND	DO.mapErrorCode IS NULL

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intCountOfDetailRecords As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************  
  Cancer Treatment Centers FML Leave Period Trailer (LPT)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Period Trailer (LPT) Record Mapping'   

Select @key = 'LPT'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- Record Type			(Field1)
	Field2,								-- Start Date			(Field2)
	Field3,								-- End Date			(Field3)
	Field4								-- Record Count			(Field4)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	@key,								-- KeyField1  
	@key,								-- KeyField2  
	@key,								-- KeyField3
	'T',								-- Record Type 			(Field1)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodStart AS DATETIME),101), -- Start Date 		(Field2)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodEnd AS DATETIME),101),   -- End Date		(Field3)
	@intCountOfDetailRecords					-- Count of Detail Records 	(Field4)
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/*******************************************************************************
  
  
  FILE #3 - Leave Intermittent 
  
  
*******************************************************************************/  


/******************************************************************  
  Cancer Treatment Centers FML Leave Intermittent Details (LID)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Intermittent Detail (LID) Record Mapping'   

Select @key = 'LID'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- D			(Field1)
	Field2,								-- SSN			(Field2)
	Field3,								-- Leave Number		(Field3)
	Field4,								-- Leave Period		(Field4)
	Field5,								-- Intermittent Leave	(Field5)
	Field6,								-- Leave Type		(Field6)
	Field7,								-- Start Date		(Field7)
	Field8,								-- End Date		(Field8)
	Field9								-- Absence Hours	(Field9)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	Lv.EventID,							-- KeyField1  
	Lv.PeriodID,							-- KeyField2  
	Lvi.IntermittentAbsenceID,					-- KeyField3
	'D',								-- D 			(Field1)
	Emp.TaxPayerID,							-- SSN 			(Field2)
	RIGHT('0000000000' + RTRIM(Lv.EventID), 10),			-- Leave Number		(Field3)
	RIGHT('0000000000' + RTRIM(Lv.PeriodID), 10),			-- Leave Period		(Field4)
	RIGHT('0000000000' + RTRIM(Lvi.IntermittentAbsenceID), 10),	-- Intermittent Leave	(Field5)
	Lv.PeriodTypeCode,						-- Leave Type		(Field6)
	CONVERT(VARCHAR(10),CAST(Lvi.BeginDate AS DATETIME),101),	-- Start Date		(Field7)
	CONVERT(VARCHAR(10),CAST(Lvi.EndDate AS DATETIME),101),		-- End Date		(Field8)
	RIGHT('0000000000' + RTRIM(CAST(ROUND(ISNULL(Lvi.HoursAbsentQuantity,0000000000),0) AS INT)), 10)	-- Absence Hours	(Field9)
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Emp.mapJobID 		= Ev.mapJobID
	And	Emp.PartyID 		= Ev.EmployeePartyID
Inner Join DataIOFMLLeave Lv
	ON 	Lv.mapJobID		= Ev.mapJobID
	And 	Lv.EventID 		= Ev.EventID
Inner Join DataIOFMLLeaveIntermittentAbsence Lvi
	ON 	Lvi.EventID 		= Lv.EventID
	AND 	Lvi.PeriodID  		= Lv.PeriodID
	AND 	Lvi.mapJobID 		= Lv.mapJobID
Where	Emp.mapJobID = @intJobID



Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************  
  Cancer Treatment Centers FML Leave Intermittent Detail Count
*******************************************************************/
Set @varLogMsg = 'Leave Period Detail (LIT) Record Count'   

SELECT 	@intCountOfDetailRecords = COUNT(*)
FROM 	DataIOGenericFMLA DO
WHERE 	DO.mapJobID = @intJobID
AND 	DO.mapRecordType = 'LID'
AND	DO.mapErrorCode IS NULL

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intCountOfDetailRecords As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************  
  Cancer Treatment Centers FML Leave Intermittent Trailer (LIT)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Leave Period Trailer (LIT) Record Mapping'   

Select @key = 'LIT'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,								-- Record Type			(Field1)
	Field2,								-- Start Date			(Field2)
	Field3,								-- End Date			(Field3)
	Field4								-- Record Count			(Field4)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	@key,								-- KeyField1  
	@key,								-- KeyField2  
	@key,								-- KeyField3
	'T',								-- Record Type 			(Field1)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodStart AS DATETIME),101), -- Start Date 		(Field2)
	CONVERT(VARCHAR(10),CAST(@dteReportingPeriodEnd AS DATETIME),101),   -- End Date		(Field3)
	@intCountOfDetailRecords					-- Count of Detail Records 	(Field4)
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




RETURN

ErrorHandler:
	--Get the SP Name from the SysObjects Table
	Select	@varSPName = Name
	From	SysObjects
	Where	ID = @@PROCID

	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RaisError(@varMessage, 16, 1)

	Return

End
Go


Exec dba.StageToDBO
Go
