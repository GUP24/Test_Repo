Create Procedure stage.sp_TCS_JobLogic_NortonHealthCare_CLI_V2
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
Purpose	:	This Proc will run job-specific logic for Norton Healthcare CLI
		Registrion feed to Unum

Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Larry Huse 4/26/2017 - Copied from sp_TCS_JobLogic_NortonHealthCare_CLI

History	:	

Notes	:	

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


Set @varStoredProc	= OBJECT_NAME(@@PROCID)	

/******************************************************************
  Discrepency #1 - different email or name for supervisor
  Get counts by supervisor and save into temp table
*******************************************************************/	
Set @varLogMsg = 'Discrepency #1 - different email or name for supervisor - get counts by supervisor'	

SELECT dw.SupervisorIdentifier, count(*) as SupRows into #t
FROM DataIOTCSFMLA2 F2
	INNER JOIN dwMapRecord8 DW
	        ON DW.EmployeeIdentifier = F2.EmployeeID
		AND DW.mapJobID = F2.mapJobID
		AND DW.CustomerIdentifier = F2.CustomerNumber
	--QC #203066
	INNER JOIN tcsIndividualInfo I
		ON I.EmployeeID = F2.EmployeeID
		AND I.mapJobID = F2.mapJobID
		AND I.WarehouseActionCode != 'D'		
		AND F2.CustomerNumber = DW.CustomerIdentifier	
	-- END
WHERE F2.mapJobID = @intJobID
GROUP BY dw.SupervisorIdentifier
HAVING COUNT(*) > 1

If @@ERROR != 0
BEGIN
	Set @intError = 1
	Goto ERRORHANDLER
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  Identify combinations of first,last and email which are not the same
  for a given Supervisor with more than 1 row
*******************************************************************/	

Set @varLogMsg = 'Identify combinations of first,last and email which are not the same per supervisor'	

SELECT DW.SupervisorIdentifier, f2.ManagerFirstName, f2.ManagerLastName, f2.ManagerEmail,count(*) as SupervisorCount into #t2
FROM DataIOTCSFMLA2 F2
INNER JOIN dwMapRecord8 DW
        ON DW.EmployeeIdentifier = F2.EmployeeID
	AND DW.mapJobID = F2.mapJobID
INNER JOIN #t t
	ON t.SupervisorIdentifier = dw.SupervisorIdentifier
	
INNER JOIN tcsIndividualInfo I
		ON I.EmployeeID = F2.EmployeeID
		AND I.mapJobID = F2.mapJobID
		AND I.WarehouseActionCode != 'D'		
		AND F2.CustomerNumber = DW.CustomerIdentifier
		
WHERE F2.mapJobID = @intJobID
GROUP BY f2.ManagerFirstName, f2.ManagerLastName, f2.manageremail,t.SupRows,DW.SupervisorIdentifier
Having COUNT(*) != t.SupRows

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/******************************************************************
  Identify division's
*******************************************************************/	

Set @varLogMsg = 'Identify divisions'	

SELECT DW.SupervisorIdentifier, CVG.Division
into #Divisions
FROM DataIOTCSFMLA2 F2
INNER JOIN dwMapRecord8 DW
        ON DW.EmployeeIdentifier = F2.EmployeeID
	AND DW.mapJobID = F2.mapJobID
INNER JOIN #t t
	ON t.SupervisorIdentifier = dw.SupervisorIdentifier
	
INNER JOIN DataIOTCSCoverage CVG
	    ON DW.mapJobID = CVG.mapJobID
	    AND DW.EmployeeIdentifier  = CVG.EmployeeID
		
WHERE F2.mapJobID = @intJobID


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/******************************************************************
 Insert Registration Records
*******************************************************************/	

Set @varLogMsg = 'Insert Registration Records'	

INSERT INTO DataIOGenericCLI
	 (	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,KeyField1
	,KeyField2
	,KeyField3
	,Field2
	,Field3
	,Field4
	,Field5
	,Field8
)
SELECT DISTINCT
	 Getdate()
	,@intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'D'
	,DW.SupervisorIdentifier
	,ISNULL(F2.ManagerFirstName,'') + ' ' + ISNULL(F2.ManagerLastName,'') + ISNULL(F2.ReportingGroup,'')
	,F2.ManagerEmail
	,DW.SupervisorIdentifier
	,ISNULL(F2.ManagerFirstName,'') + ' ' + ISNULL(F2.ManagerLastName,'')
	,F2.ManagerEmail
	,F2.ReportingGroup
	,D.Division
FROM DataIOTCSFMLA2 F2
	INNER JOIN dwMapRecord8 DW
		ON DW.EmployeeIdentifier = F2.EmployeeID
			and DW.mapJobID = F2.mapJobID
	left join #Divisions D
		on DW.SupervisorIdentifier = D.SupervisorIdentifier

WHERE F2.mapJobID = @intJobID


IF @@ERROR != 0
BEGIN
	Set @intError = 1
	Goto ERRORHANDLER
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
 Insert Registration Discrepancy 2 Records
*******************************************************************/	

Set @varLogMsg = 'Insert Registration Discrepancy 2 Records'	

INSERT INTO DataIOGenericCLI
	 (mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field8
)
SELECT DISTINCT
	 Getdate()
	,@intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'X2'
	,'X2'
	,F2.EmployeeID
	,'X2'
	,DW.SupervisorIdentifier
	,'Discrepancy'
	,DW.SupervisorIdentifier
	,F2.ManagerFirstName + ' ' + F2.ManagerLastName
	,F2.ManagerEmail
	,F2.ReportingGroup
	,D.Division
FROM DataIOTCSFMLA2 F2
	INNER JOIN dwMapRecord8 DW
		ON DW.EmployeeIdentifier = F2.EmployeeID
			and DW.mapJobID = F2.mapJobID
	left join #Divisions D
		on DW.SupervisorIdentifier = D.SupervisorIdentifier

WHERE F2.mapJobID = @intJobID
AND (
	LTRIM(RTRIM(ISNULL(F2.ManagerEmail,'')))=''
	OR
	LTRIM(RTRIM(ISNULL(F2.ManagerLastName,'')))=''
	OR
	LTRIM(RTRIM(ISNULL(F2.ManagerFirstName,'')))=''
	)


IF @@ERROR != 0
BEGIN
	Set @intError = 1
	Goto ERRORHANDLER
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/******************************************************************
 Insert Discrepency Records
*******************************************************************/	

Set @varLogMsg = 'Discrepency #1 -  Insert Discrepency Records'	

INSERT INTO DataIOGenericCLI
	 ([mapDataChangeDate],
	[mapJobID],
	[mapJobRunLogID],
	[mapDirectionFlag],
	[mapSystemID],
	[mapClientID],
	[mapRecordType],
	[mapActionCode],
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1],
	[Field2],
	[Field3],
	[Field4],
	[Field5],
	[Field8]
)
SELECT DISTINCT
	Getdate(),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	'X1',
	'X1',   --mapActionCode
	[DW].[SupervisorIdentifier],
	ISNULL([F2].[ManagerEmail],''),
        ISNULL(F2.ManagerFirstName,'') + ' ' + ISNULL(F2.ManagerLastName,'') + ISNULL(F2.ReportingGroup,''),		
	'Discrepancy',
	[DW].[SupervisorIdentifier],
	ISNULL(F2.ManagerFirstName,'') + ' ' + ISNULL(F2.ManagerLastName,''),
	[F2].[ManagerEmail],
	[F2].[ReportingGroup],
	D.Division
FROM DataIOTCSFMLA2 F2
	INNER JOIN dwMapRecord8 DW
		ON DW.EmployeeIdentifier  = F2.EmployeeID
		AND DW.mapJobID = F2.mapJobID
	INNER JOIN #t2 t
		ON t.SupervisorIdentifier = dw.SupervisorIdentifier
	left join #Divisions D
		on T.SupervisorIdentifier = D.SupervisorIdentifier

WHERE F2.mapJobID = @intJobID



IF @@ERROR != 0
BEGIN
	Set @intError = 1
	Goto ERRORHANDLER
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

drop table #t
drop table #t2
drop table #Divisions



RETURN

ErrorHandler:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
