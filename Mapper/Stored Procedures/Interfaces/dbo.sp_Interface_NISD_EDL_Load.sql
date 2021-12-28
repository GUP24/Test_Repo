CREATE PROCEDURE stage.sp_Interface_NISD_EDL_Load	(	@intEmployersID 	as int,
														@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Census inbound data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		09/29/2003		Created

History:	Thuy Bui		04/06/2004		Modified
											Archive BAFFInEmployeeCoverage to ArchiveBAFFInEmployeeCoverage

Notes:		ActionFlag in the EDL Table will be
				SU 		- Record was Sync'd - Update Required
				SN 		- Record was Sync'd - No Action Required
				SIMC 	- SSN was in Multiple Companies with different BCN
				NPROD 	- No Product for the selcted Employee
				
			R.Collins		08/24/2005		Removed TRUNC. and replaced with Delete from
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE	@varStaticFileName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 410
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


--Purge the data for the load
DELETE
FROM	BAFFInEmployeeCoverage
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- BAFFInEmployeeCoverage --
************************************************************/
INSERT	INTO BAFFInEmployeeCoverage(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABegin],
		[COBRAEnd],
		[COBRAPaidThru],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCOBRAFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[OptionComponent1],
		[OptionComponent2],
		[OptionComponent3],
		[OptionComponent4],
		[OptionComponent5],
		[OptionComponent6],
		[OptionComponent7],
		[OptionComponent8],
		[OptionComponent9],
		[TerminationAssignmentDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				Null,                                                    		-- [PersonsID]
				Null,                                                    		-- [PersonsMapperID]
				Null,                                                    		-- [DependentsMapperID]
				Null,                                                    		-- [MapperID]
				'EC',                                                   		-- [RecordType]
				P.[OwnerSSN],                                                   -- [SSN]
				CASE LTRIM(RTRIM(P.[Product]))
					WHEN 'PS CRITCARE' THEN '26'
					WHEN 'CNCR ASSIST' THEN '24'
					ELSE 'XX'
				END,                                                   			-- [ProductsID]
				CASE LTRIM(RTRIM(P.[Product]))
					WHEN 'PS CRITCARE' THEN '1'
					WHEN 'CNCR ASSIST' THEN '1'
					ELSE 'XX'
				END,                                                    		-- [OptionsID]
				Null,                                                       	-- [HasCOB]
				'0',                                             				-- [CoverageLevelsID]
				CONVERT(varchar, CAST(P.[PolicyDate] AS datetime), 101),        -- [CoverageBeginDate]
				CONVERT(varchar, CAST(P.[PolicyDate] AS datetime), 101),        -- [CoverageChangeDate]
				CASE P.[Status]
					WHEN '75' THEN CONVERT(varchar, GETDATE(), 101)
					ELSE Null
				END,                                              				-- [CoverageEndDate]
				Null,                                                       	-- [COBRABegin]
				Null,                                                       	-- [COBRAEnd]
				Null,                                                       	-- [COBRAPaidThru]
				Null,                                                       	-- [EventDate]
				Null,                                                       	-- [PCPName1]
				Null,                                                       	-- [PCPName2]
				P.[BillPremium],                                                -- [PayPeriodCost]
				'0',                                                   			-- [GoalAmount]
				P.[BillPremium],                                                -- [MonthlyCost]
				'0',                                               				-- [MonthlyPremium]
				'0',                                               				-- [Volume]
				Null,                                                       	-- [EmployerKey]
				Null,                                                       	-- [ElectionTypeName]
				Null,                                                       	-- [EventName]
				Null,                                                       	-- [CoverageCOBRAFlag]
				Null,  	-- [DataChangeDate]
				CONVERT(varchar, CAST(P.[PolicyDate] AS datetime), 101),        -- [ProductStartDate]
				CONVERT(varchar, CAST(P.[PolicyDate] AS datetime), 101),        -- [CarrierStartDate]
				Null,                                                       	-- [CarrierTerminationDate]
				Null,                                                       	-- [ProdOptCovTerminationDate]
				CONVERT(varchar, CAST(P.[PolicyDate] AS datetime), 101),        -- [CoverageCostChangeDate]
				P.[BillPremium],                                                -- [PayPeriodCostPosttax]
				P.[BillPremium],                                                -- [MonthlyCostPosttax]
				'0',                                                       		-- [TaxFlag]
				Null,                                                       	-- [ConfirmationFlag]
				Null,                                                       	-- [ConfirmationDateTime]
				Null,                                                       	-- [PseudoSSN]
				Null,                                                       	-- [EmployeeGUID]
				Null,                                                       	-- [EstPCP1Patient]
				Null,                                                       	-- [EstPCP2Patient]
				Null,                                                       	-- [AssignmentDate]
				Null,                                                       	-- [BillingCode]
				Null,                                                       	-- [PriorMonthCoverage]
				Null,                                                       	-- [OptionComponent1]
				Null,                                                       	-- [OptionComponent2]
				Null,                                                       	-- [OptionComponent3]
				Null,                                                       	-- [OptionComponent4]
				Null,                                                       	-- [OptionComponent5]
				Null,                                                       	-- [OptionComponent6]
				Null,                                                       	-- [OptionComponent7]
				Null,                                                       	-- [OptionComponent8]
				Null,                                                       	-- [OptionComponent9]
				Null,                                                       	-- [TerminationAssignmentDate]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	DataInNISDH02CancerCritialIllness AS P 
		)


update	ec
set		SSN = '0' + SSN
from	baffinemployeecoverage as ec
where	mapJobsID = @intJobsID
AND		len(SSN) = 8


update	ec
set		SSN = LEFT(SSN, 3) + '-' + SUBSTRING(SSN, 4, 2) + '-' + RIGHT(SSN, 4)
from	baffinemployeecoverage as ec
where	mapJobsID = @intJobsID
AND		len(SSN) = 9


--Clear the Tables
EXEC sp_dt_MoveBAFFInECToEDLTable	@intEmployersID,
									@intJobsID


DELETE
FROM	ArchiveBAFFInEmployeeCoverage
WHERE	mapJobsID = @intJobsID


INSERT	INTO ArchiveBAFFInEmployeeCoverage
SELECT	*
FROM	BAFFInEmployeeCoverage
WHERE	mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_NISD_EDL						@intEmployersID, @intJobsID


-- Clean out the table first
DELETE FROM DataOrphanRecord


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
/*
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
