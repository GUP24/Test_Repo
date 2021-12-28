Create  Procedure [STAGE].sp_JobLogic_CoPERA_Q01
							(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intLogLoadID		as int,
								@intTestMode		as int,
								@intAuditMode		as int,
								@intTrackChanges 	as int
							)

As Begin


/******************************************************************
Purpose :	This Proc will create the DataIOGeneric records for
			Colarado Pera Q01 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Sean Macklin	06-Jan-2012

History:

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobID 			= 1866
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0



EXEC 	sp_JobLogic_CoPERA_Q01	@intEmployersID, 
								@intJobID,
								@intLogLoadID,
								@intTestMode,
								@intAuditMode,
								@intTrackChanges
*******************************************************************/

Declare @intError				int
Declare @varMessage				varchar(255)
Declare @varSPName				varchar(50)
Declare @varStoredProc			varchar(200)
Declare @varLogMsg				varchar(500)
Declare @key					varchar(30) 
Declare @intSystemID			int

Set @intSystemID = 3
Set @varStoredProc = 'sp_JobLogic_CoPERA_Q01'

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID 	= 68
	SET 	@intJobID 			= 1866
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

Set NoCount On

/******************************************************************
Header Record Mapping
*******************************************************************/
Set @varLogMsg = 'Header Record Mapping'	

Select @key = 'H'

Insert Into DataOutPERAQ01Header (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	IncludeInFile,
	ArchiveData,
	RecordType,
	TPAName,
	Date)
Select Distinct
	@intEmployersID,															-- mapEmployersID
	@intJobsId,																	-- mapJobsID
	@intLogLoadID,																-- mapFileLoadLogID
	Null,																		-- PersonsID,
	Null,																		-- SubscriberMapperID,
	Null,																		-- IsSubscriber,
	Null,																		-- PersonsMapperID,
	Null,																		-- DependentsMapperID,
	Null,																		-- MapperID,
	
1,																			-- IncludeInFile
	1,																			-- ArchiveData
	'H',																		-- Record Type
	'UNUM',																		-- TPA Name
	Convert (Char(8),GetDate(),112)												-- Date

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobsId, @intLogLoadID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping' 

DBCC CHECKIDENT (DataOutPERAQ01Detail,Reseed,0)

Insert Into DataOutPERAQ01Detail (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	IncludeInFile, 
	ArchiveData,
	ApplicationCode,
	PlanCode,
	ApplicationNumber,
	ClientKeyDisplay,
	ClientKey,
	Name,
	Street1,
	Street2,
	CityStateZipCode,
	UserLinkField1,
	UserLinkField2,
	ReviewField4)
Select Distinct
	@intEmployersID,												-- mapEmployersID
	@intJobsId,														-- mapJobsID
	@intLogLoadID,													-- mapFileLoadLogID
	P.PersonsID, 													-- PersonsID,
	P.MapperID,														-- SubscriberMapperID,
	1, 																-- IsSubscriber,
	P.MapperID,														-- PersonsMapperID,
	P.MapperID,														-- DependentsMapperID,
	P.MapperID,														-- MapperID,
	1,																-- IncludeInFile
	1,																-- ArchiveData
	'TPA',															-- Application Code
	'TPA',															-- Plan Code
	'NYL' + Replace (P.SSN,'-',''),									-- Application Number
	'NYL' + Replace (P.SSN,'-',''),									-- Client Key Display
	'NYL' + Replace (P.SSN,'-',''),									-- Client Key
	Left (RTrim (IsNull (P.FirstName,'')) + ' ' + RTrim (IsNull (Left (P.MiddleName,1),'')) + ' ' + RTrim (IsNull (P.LastName,'')),50),		-- Name
	P.Address,														-- Street1
	Case P.Country
		When 'USA' Then IsNull (P.Address2,IsNull (P.City,'') + ', ' + IsNull (P.State,'') + ', ' + IsNull (P.Zip,''))
		Else IsNull (P.City,'') + ', ' + IsNull (P.State,'') + ', ' + IsNull (P.Zip,'')
	End,										-- Street2
	Case P.Country
		When 'USA' Then 
			Case When P.Address2 Is Null Then '' Else IsNull (P.City,'') + ', ' + IsNull (P.State,'') + ', ' + IsNull (P.Zip,'') End
		Else P.Country
	End,										-- City-State-Zip Code
	Convert (VarChar(10),P.DateOfBirth,101), -- User Link Field 1
	P.SSN,															-- User Link Field 2
	'UNUM' -- Review Field 4
From Persons50 AS P
Inner Join camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
Inner Join PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
Inner Join camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
Where	P.mapJobsID = @intJobsID
	And PROD.[EmployerKey] = '74'
	And IsNull (PC.CoverageEndDate,GetDate()) >= GetDate ()
Order By P.SSN

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Update DataOutPERAQ01Detail
	Set RecordNumber = Right ('000000000' + Cast (RecordId As Varchar(9)),9)
From DataOutPERAQ01Detail		

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobsId, @intLogLoadID, 0, @varStoredProc, @varLogMsg 

If @@ERROR != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

/****************************************************************** 
  Trailer Record Mapping 
*******************************************************************/ 
Set @varLogMsg = 'Trailer Record Mapping' 

Declare @RecCount Int
Select @RecCount = count (*)
From DataOutPERAQ01Detail
Where mapJobsId = @intJobsId

Select @key = 'T'

Insert Into DataOutPERAQ01Trailer (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	IncludeInFile,
	ArchiveData,
	RecordType,
	RecordCount)
Select Distinct 
	@intEmployersID,															-- mapEmployersID
	@intJobsId,																	-- mapJobsID
	@intLogLoadID,																-- mapFileLoadLogID
	Null,																		-- PersonsID,
	Null,																		-- SubscriberMapperID,
	Null,																		-- IsSubscriber,
	Null,																		-- PersonsMapperID,
	Null,																		-- DependentsMapperID,
	Null,																		-- MapperID,
	1,																			-- IncludeInFile
	1,																			-- ArchiveData
	'T',																		-- RecordType
	Right ('000000000' + Cast (@RecCount As VarChar(9)),9)						-- Record Count

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobsId, @intLogLoadID, 0, @varStoredProc, @varLogMsg 

If @@ERROR != 0
	Begin
		Set @intError = 1 
		Goto ERRORHANDLER 
	End

Return


ERRORHANDLER:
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
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	RaisError(@varMessage, 16, 1)

	Return

End

go
dba.stagetodbo
go
