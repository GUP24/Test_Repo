Create Procedure stage.sp_CustomTrackChange_NortonHealthcare_CLI_Registration
						(
							@intClientID		as int,
							@intJobID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run custom track change logic for the CLI registraion feed to Unum
		from the Norton Healthcare TCS file, record 08 and carNortonHealthCareTCSMapping

Inputs	:	ClientID
		JobID
		JobRunLogID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Richard Collins		20-Feb-2014

Notes	:	New Feed QC #189083

History	:	QC #203066 - Add logic to error out "Removed" records
		where the supervisor code is still in use and was dropped due to 
		a change from an invalid Report Group to a valid one.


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
	SET	@intJobID 		= 3342
	SET	@intJobRunLogID		= -1
	SET	@intTestMode 		= 1
	SET	@intAuditMode		= 0
	SET	@intTrackChanges	= 0
*/


Set @varStoredProc	= 'sp_CustomTrackChange_NortonHealthcare_CLI_Registration'	

select distinct SupervisorIdentifier, DepartmentCode
into #Record8
from dwMapRecord8
where mapJobID = @intJobID

select mapRecordID,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5
into #DataIOGenericCLI
from DataIOGenericCLI DIO
WHERE DIO.mapJobID = @intJobID

select mapRecordID
into #RecordsToErrorOut
from #DataIOGenericCLI
where not exists (select *
				from #Record8
				where #Record8.SupervisorIdentifier = #DataIOGenericCLI.Field2
					and convert(int,isnull(#Record8.DepartmentCode,-1)) = convert(int,isnull(#DataIOGenericCLI.Field5,-1)))

--update DIO
--SET mapErrorCode = '50'
--FROM DataIOGenericCLI DIO
--	inner join #RecordsToErrorOut
--		on #RecordsToErrorOut.mapRecordID = DIO.mapRecordID
--WHERE DIO.mapJobID = @intJobID
--AND mapRecordType = 'D'
--AND mapErrorCode is NULL
--AND ISNULL(mapActionCode,'') != 'T'



/******************************************************************
  	
  Error out Discrepency records (X1 or (X2) added back from archive as terminations

*******************************************************************/	
Set @varLogMsg = 'TC - Error out Discrepency records (X1 or (X2) added back from archive as terminations'	


UPDATE DIO
SET mapErrorCode = '1'
FROM DataIOGenericCLI DIO
WHERE DIO.mapJobID = @intJobID
AND DIO.mapActionCode IN ('X1','X2')
AND ISNULL(DIO.mapActionCode,'') = 'T'

IF @@ERROR != 0   
BEGIN  
	Set @intError = 1  
	Goto ERRORHANDLER  
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  	
  Mark Change Records for Add/Remove Pairs
  This occurs since there is no primary key indicating who is a
  supervisor so changes appear as new records and this causes the old
  record to get added back as a term.

*******************************************************************/	
Set @varLogMsg = 'TC - Mark Change Detail Record Type for Adds based on change'	


UPDATE C2
SET mapActionCode = 'C'
FROM DataIOGenericCLI C1
	INNER JOIN DataIOGenericCLI C2
		ON C1.Field2 = c2.Field2
		AND C1.mapRecordType = C2.mapRecordType
		-- Old record is terminated 
		AND C1.mapActionCode = 'T'
		-- new record (changed) is Add
		AND C2.mapActionCode = 'A'
		AND C1.mapJobID = C2.mapJobID
WHERE C1.mapJobID = @intJobID
AND   C1.mapRecordType = 'D'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  	
  Error Term Records for Add/Remove Pairs

*******************************************************************/	
Set @varLogMsg = 'TC - Error Term Records for Add/Remove Pairs'	

UPDATE C1
SET mapErrorCode = '2'
FROM DataIOGenericCLI C1
	INNER JOIN DataIOGenericCLI C2
		ON C1.Field2 = c2.Field2
		AND C1.mapRecordType = C2.mapRecordType
		-- Old record is terminated 
		AND C1.mapActionCode = 'T'
		-- new record (changed) is Add but was changed to C in update
		-- statement above
		AND C2.mapActionCode = 'C'
		AND C1.mapJobID = C2.mapJobID
WHERE c1.mapJobID = @intJobID
AND   C1.mapRecordType = 'D'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************

  QC #203066  	
  
  Error Term Records for Removed supervisor code is still in use and was dropped due to 
  a change from an invalid Report Group to a valid one.

*******************************************************************/	

Set @varLogMsg = 'TC - Save non removed records into temp #t'


--Save all Non-removed Records into temp #t
SELECT DISTINCT KeyField1 
INTO #t 
FROM DataIOGenericCLI
WHERE mapjobid = @intJobID
AND mapRecordType = 'D'
AND mapErrorCode is NULL
AND ISNULL(mapActionCode,'') != 'T'


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************

  Error out any Removed Record which still
  are being sent on the TCS Record 08 file
  this is to prevent sending "removed" records
  due to changes from a 99999 type report group (for example)
  into a valid report group due to the composite key
  nature of deriving a unique row per supervisor and report groups
  for all other logic

*******************************************************************/	

Set @varLogMsg = 'Error code 3 - Invalid Remove Records for valid supervisor code'

UPDATE d
SET mapErrorCode = '3'
FROM DataIOGenericCLI d
	INNER JOIN #t t
	  ON t.KeyField1 = d.KeyField1
WHERE d.mapJobID = @intJobID
AND d.mapRecordType = 'D'
AND d.mapErrorCode is NULL
AND mapActionCode = 'T'



EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************

  END QC #203066 Modifications
  
*******************************************************************/	


/******************************************************************
  	Update Action Reason (Field 1)
  	New - mapActionCode = 'A'
  	Changed - mapActionCode = 'C'
  	Removed - mapActionCode = 'T'
*******************************************************************/	
Set @varLogMsg = 'TC - Update Action Reason'	

UPDATE DIO
SET Field1 = CASE 
		WHEN mapActionCode = 'A' THEN 'New'
		WHEN mapActionCode = 'C' THEN 'Changed'
		WHEN mapActionCode = 'T' THEN 'Removed'
             END
FROM DataIOGenericCLI DIO
WHERE mapJobID = @intJobID
AND mapActionCode in ('A','C','T')


IF @@ERROR != 0   
BEGIN  
	Set @intError = 1  
	Goto ERRORHANDLER  
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/******************************************************************
  	Update Previous Manager Name
  	Field 3 is the Manager Name Field
  	Field 6 is the Previous Manager Name Field
*******************************************************************/	
Set @varLogMsg = 'TC - Update Previous Manager Name Address'	

UPDATE DIO
SET Field6 = ADIO.Field3
FROM DataIOGenericCLI DIO
	INNER JOIN ArchiveDataIOGenericCLI ADIO
		ON DIO.mapJobID = ADIO.mapJobID
		AND DIO.KeyField1 = ADIO.KeyField1
		AND DIO.mapRecordType = ADIO.mapRecordType
WHERE DIO.mapJobID = @intJobID
AND DIO.mapActionCode = 'C'
AND DIO.Field3 != ADIO.Field3

IF @@ERROR != 0   
BEGIN  
	Set @intError = 1  
	Goto ERRORHANDLER  
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
  	Update Previous Manager Email
  	Field 4 is the Manager Email Field
  	Field 7 is the Previous Manager Email Field
*******************************************************************/	
Set @varLogMsg = 'TC - Update Previous Manager Email Address'	


UPDATE DIO
SET Field7 = ADIO.Field4
FROM DataIOGenericCLI DIO
	INNER JOIN ArchiveDataIOGenericCLI ADIO
		ON DIO.mapJobID = ADIO.mapJobID
		AND DIO.KeyField1 = ADIO.KeyField1
		AND DIO.mapRecordType = ADIO.mapRecordType
WHERE DIO.mapJobID = @intJobID
AND DIO.mapActionCode = 'C'
AND DIO.Field4 != ADIO.Field4

IF @@ERROR != 0   
BEGIN  
	Set @intError = 1  
	Goto ERRORHANDLER  
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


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
