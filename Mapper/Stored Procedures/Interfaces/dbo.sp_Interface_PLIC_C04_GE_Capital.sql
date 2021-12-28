CREATE PROCEDURE stage.sp_Interface_PLIC_C04_GE_Capital(	@intEmployersID as int,
													@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C04 GE Capital Interface

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	11/05/2001

History:	Hung Bui	11/14/2001	Added code to remove COBRA employees (Account = '7')
			Hung Bui	11/19/2001	Added code to put '   ' in DNOC
			Hung Bui	12/12/2001	Removed code that set DNClass = 'P' according to spec doc version 1.7
			Hung Bui	01/14/2002	Added logic for 5.3.1, 5.3.2, and 5.3.3.
			Hung Bui	04/12/2002	Added logic for version 1.13.
									If the employee is deceased and the BAFF Dental Coverage Level code is 6, 7, or 8 then
									the demographic data on the record s/b sent from the surviving spouse record.
									A termination record needs to be sent for employee information.
*******************************************************************/

DECLARE @intErrorCode 			int 
DECLARE @intLogLoadID			int

DECLARE @dteForSP				smalldatetime

DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate				smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE @varFileName			varchar(255)

DECLARE @intPersonsID			int

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 200
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT ,@varLSServerName OUTPUT,@varLSDatabaseName OUTPUT,@intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
CONSOLIDATE CAMPUS TABLES
Get the Next LogLoad ID
*************************************************************************/
--exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 
--															1, 1, 1, 1, 1, 1
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	
							@intEmployersID, 
							@intJobsID, 
							@varLSPrefix, 
							@intEmployers 				= 1,
							@intEmployersLocation 		= 1,
							@intProducts 				= 1,
							@intOptions 				= 1,
							@intOrgFieldsValues 		= 1,
							@intPayCycleAndCalendar		= 1,
							@intClassesOptions 			= 0,
							@intClasses 				= 1,
							@inteePersonStatus 			= 0,
							@intNegativesOptions 		= 0,
							@inteeCoverageLevels 		= 0,
							@intOptionsCoverageLevels 	= 0,
							@inteeEvents 				= 0,
							@inteeElectionType 			= 0,
							@inteeDependentRelation 	= 0

SELECT	@intCampusEmployersID = EmployersID
FROM	camEmployers
WHERE	EmployerKey = CAST(@intEmployersID AS VARCHAR)

SET @dteForSP = DATEADD(m, 1, GetDate())
SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
--PRINT @varSQL
EXEC (@varSQL)

--Get the Dependent Records
SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
EXEC (@varSQL)

/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL


/*************************************************************************
BUSINESS RULES
SP Run from Production Server
*************************************************************************/
-- SET @varSQL =  @varLSPrefix + '[$sp_Name] ' + CAST(@intEmployersID as varchar)
-- EXEC (@varSQL)


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
exec sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 			@intEmployersID, @intJobsID, @intLogLoadID
-- exec sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID

-- HTB CODECHANGE 04/12/2002
-- If the employee is deceased and the BAFF Dental Coverage Level code is 6, 7, or 8 then
-- the demographic data on the record s/b sent from the surviving spouse record.
-- A termination record needs to be sent for employee information.
exec sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID
-- exec sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

exec sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
exec sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

--exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate			@intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
-- Extract Persons, PersonCoverage, and Dependents tables
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1


/*************************************************************************
CONVERSION
*************************************************************************/


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_C04_GECapital	@intEmployersID, @intJobsID

-- Location Name
UPDATE	GE
SET		LocationName = EL.EmployerKey
FROM	DataOutPLICC04GECapital AS GE
			INNER JOIN camEmployers AS E
				ON CAST(GE.mapEmployersID AS VARCHAR) = E.EmployerKey
			INNER JOIN camEmployersLocation AS EL
				ON E.EmployersID = EL.EmployersID
				AND EL.EmployersLocationID = CAST(GE.LocationName AS int)
WHERE	GE.mapEmployersID = @intEmployersID
AND		GE.mapJobsID = @intJobsID

-- OrgFieldsValues conversion

-- PayrollCode == OrgField1ID
UPDATE	GE
SET		PayrollCode = OFV.EmployerKey
-- SELECT	GE.PayrollCode, OFV.EmployerKey
FROM	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
		INNER JOIN camOrgFieldsValues31 AS OFV ON OFV.EmployersID = E.EmployersID
			AND OFV.OrgFieldID = GE.PayrollCode
WHERE	GE.mapEmployersID = @intEmployersID	
AND		GE.mapJobsID = @intJobsID

-- CostCode == OrgField2ID
UPDATE	GE
SET		CostCode = OFV.EmployerKey
-- SELECT	GE.CostCode, OFV.EmployerKey
FROM	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
		INNER JOIN camOrgFieldsValues31 AS OFV ON OFV.EmployersID = E.EmployersID
			AND OFV.OrgFieldID = GE.CostCode
WHERE	GE.mapEmployersID = @intEmployersID	
AND		GE.mapJobsID = @intJobsID

-- Account == OrgField3ID
UPDATE	GE
SET		Account = OFV.EmployerKey
-- SELECT	GE.Account, OFV.EmployerKey
FROM	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
		INNER JOIN camOrgFieldsValues31 AS OFV ON OFV.EmployersID = E.EmployersID
			AND OFV.OrgFieldID = GE.Account
WHERE	GE.mapEmployersID = @intEmployersID	
AND		GE.mapJobsID = @intJobsID

-- SiteCode == OrgField7ID
UPDATE	GE
SET		LocationCode = OFV.EmployerKey
-- SELECT	GE.LocationCode, OFV.EmployerKey
FROM	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
		INNER JOIN camOrgFieldsValues31 AS OFV ON OFV.EmployersID = E.EmployersID
			AND OFV.OrgFieldID = GE.LocationCode
WHERE	GE.mapEmployersID = @intEmployersID	
AND		GE.mapJobsID = @intJobsID

-- Set Class Code to P == Premium Waiver for all LTD employees	
UPDATE	DataOutPLICC04GECapital
SET		LBClass = CASE WHEN LBChangeDate IS NULL THEN NULL
					ELSE 'P'
					END,
		WIClass = CASE WHEN WIChangeDate IS NULL THEN NULL
					ELSE 'P'
					END,
		DPClass = CASE WHEN DPChangeDate IS NULL THEN NULL
					ELSE 'P'
					END
/*SET		LBClass = 'P',
--		DNClass = 'P',	Remmed this out according to spec doc version 1.7
		WIClass = 'P',
		DPClass = 'P'*/
WHERE	CAST(eeClassID AS int) IN (32, 33)	-- LTD employees class ids
AND		mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID

-- Remove COBRA employees info
DELETE	DO
FROM	DataOutPLICC04GECapital DO
		INNER JOIN Persons P ON DO.PersonsID = P.PersonsID
		INNER JOIN camClasses C ON P.eeClassID = C.eeClassID
WHERE	(CAST(Account AS int) = 7	-- This is COBRA employee
		OR
		C.EmployerKey = '7') 		-- CCR - Eliminate Class 7 (COBRA)
AND		DO.mapEmployersID = @intEmployersID	
AND		DO.mapJobsID = @intJobsID

exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'RehireDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'LBChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DNChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'WIChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DPChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'ArrearsDate', 112 --20

/*
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'RehireDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'LBChangeDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DNChangeDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'WIChangeDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DPChangeDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'ArrearsDate', '-', NULL
*/

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'GEFinance' + CONVERT(varchar, GetDate(), 20) + '_wrn.html'
WHERE 	mapJobsID = @intJobsID


-- On the GE Finance Layout, if the employee has waived or declined dental,
-- then the option field would be space filled.
UPDATE	DataOutPLICC04GECapital
SET		DNOC = '   '
WHERE	((DNOC = '000')
		OR (DNOC = '005')
		OR (DNOC = '006'))


-- Take this code out when we hit 2002 (HTB)
/*
UPDATE	DataOutPLICC04GECapital
SET		EffectiveDate = '20020101'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
*/


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', 112 --20
--exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', '-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'SSN', '-', NULL

exec sp_br_ZeroPad				@intEmployersID, @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
ARCHIVE TABLE
*************************************************************************/
--See if there are people that have already been termd and sent to the carrier
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC04GECapital AS DO
		INNER JOIN HistoryDataOutPLICC04GECapital AS DOH
			ON 	DO.mapEmployersID = DOH.mapEmployersID
			AND DO.mapJobsID = DOH.mapJobsID
			AND	DO.SSN = DOH.SSN
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL


INSERT 	INTO DataOutPLICC04GECapital 

SELECT 	@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		-- [RecordID],
		ADO.[PersonsID],
		ADO.[LocationName],
		ADO.[PayrollCode],
		ADO.[eeClassID],
		ADO.[Account],
		ADO.[LastName],
		ADO.[FirstName],
		ADO.[MiddleInitial],
		ADO.[Sex],
		ADO.[DOB],
		ADO.[SSN],
		ADO.[EffectiveDate],
		ADO.[TermDate],
		ADO.[RehireDate],
		ADO.[CostCode],
		ADO.[LocationCode],
		ADO.[LBChangeDate],
		ADO.[LBClass],
		ADO.[DNChangeDate],
		ADO.[DNClass],
		ADO.[DNOC],
		ADO.[WIChangeDate],
		ADO.[WIClass],
		ADO.[DPChangeDate],
		ADO.[DPClass],
		ADO.[ArrearsDate],
		ADO.[ErrorFlag],
		'TERMD' --[ActionFlag]
FROM	ArchiveDataOutPLICC04GECapital ADO
		LEFT JOIN DataOutPLICC04GECapital DO 
			ON 	ADO.mapEmployersID = DO.mapEmployersID
			AND ADO.mapJobsID = DO.mapJobsID
			AND	ADO.SSN = DO.SSN
WHERE	ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND		DO.SSN IS NULL


IF @intTestMode = 0
	BEGIN
		-- Transfers
		-- Update record's ActionFlag field in ArchiveDataOutPLICC04GECapital table to 'TRMED'
		-- for person(s) that transferred (i.e. having new GE Group Account value)
		UPDATE	Arc
		SET		ActionFlag = 'TRMED'
		FROM	ArchiveDataOutPLICC04GECapital AS Arc
					INNER JOIN DataOutPLICC04GECapital AS Out ON Out.SSN = Arc.SSN
		WHERE	Out.Account != Arc.Account

		-- HTB CODECHANGE 04/12/2002
		-- Update record's ActionFlag field in ArchiveDataOutPLICC04GECapital table to 'TRMED'
		-- for person(s) that are deceased since last pull
		UPDATE	Arc
		SET		ActionFlag = 'TRMED'
		FROM	ArchiveDataOutPLICC04GECapital AS Arc
					-- Arc.SSN does not contain dashes
					INNER JOIN Persons AS P ON LEFT(P.SSN, 3) + SUBSTRING(P.SSN, 5, 2) + RIGHT(P.SSN, 4) = Arc.SSN
		WHERE	P.mapEmployersID = @intEmployersID
		AND		P.mapJobsID = @intJobsID
		AND		P.eePersonStatusID = 2		-- Death 

		-- HTB CODECHANGE 04/12/2002
		-- Update TermDate with either TerminationDate, DeathDate, or ClassDate
		UPDATE	Arc
		SET		TermDate = 
					CASE 
						-- Termination, Terminated-COBRA, Terminated with Severance, Terminated with Pay
						WHEN P.eePersonStatusID IN (1, 6, 13, 15) THEN CAST(P.TerminationDate AS VARCHAR)
						-- HTB CODECHANGE 04/12/2002
						-- Death
						WHEN P.eePersonStatusID = 2 THEN CAST(P.DeathDate AS VARCHAR)
						ELSE CAST(P.ClassDate AS VARCHAR)
					END
		FROM	ArchiveDataOutPLICC04GECapital AS Arc
					-- Arc.SSN does not contain dashes
					INNER JOIN Persons AS P ON LEFT(P.SSN, 3) + SUBSTRING(P.SSN, 5, 2) + RIGHT(P.SSN, 4) = Arc.SSN
		WHERE	P.mapEmployersID = @intEmployersID
		AND		P.mapJobsID = @intJobsID
		AND		Arc.ActionFlag = 'TRMED'


		UPDATE	Out
		SET		[EffectiveDate] = Arc.[TermDate]
		FROM	ArchiveDataOutPLICC04GECapital AS Arc
					INNER JOIN DataOutPLICC04GECapital AS Out ON Out.SSN = Arc.SSN
		WHERE	Out.Account != Arc.Account


		-- HTB CODECHANGE 04/12/2002
		-- If the employee is deceased and the BAFF Dental Coverage Level code is 6, 7, or 8 then
		-- the demographic data on the record s/b sent from the surviving spouse record.
		-- A termination record needs to be sent for employee information.
		--	4/17/2002 - CCR Added Check for DeathDate to Replace the SS Info over top the Employee's
		UPDATE	O
		SET		O.[LastName] = D.[LastName],
				O.[FirstName] = D.[FirstName],
				O.[MiddleInitial] = D.[MiddleName],
				O.[Sex] = D.[Gender],
				O.[DOB] = D.[DateOfBirth],
				O.[SSN] = D.[SSN],
				/*
				O.[LBClass] = CASE 
								WHEN O.LBClass IS NULL THEN NULL
								ELSE 'N'
								END,
				O.[WIClass] = CASE
								WHEN O.WIClass IS NULL THEN NULL
								ELSE 'N'
								END,
				O.[DPClass] = CASE
								WHEN O.DPClass IS NULL THEN NULL
								ELSE 'N'
								END,
				O.[LBChangeDate] = CASE
								WHEN O.LBChangeDate IS NULL THEN NULL
								ELSE P.DeathDate
								END,
				O.[WIChangeDate] = CASE
								WHEN O.WIChangeDate IS NULL THEN NULL
								ELSE P.DeathDate
								END,
				O.[DPChangeDate] = CASE
								WHEN O.DPChangeDate IS NULL THEN NULL
								ELSE P.DeathDate
								END
				*/
				O.[LBClass] = NULL,
				O.[WIClass] = NULL,
				O.[DPClass] = NULL,
				O.[LBChangeDate] = NULL,
				O.[WIChangeDate] = NULL,
				O.[DPChangeDate] = NULL,
				O.[DNChangeDate] = CASE
								WHEN O.DNChangeDate IS NULL THEN '999'
								ELSE O.DNChangeDate 
								END
		FROM	DataOutPLICC04GECapital AS O
					INNER JOIN Persons AS P ON LEFT(P.SSN, 3) + SUBSTRING(P.SSN, 5, 2) + RIGHT(P.SSN, 4) = O.SSN
					INNER JOIN Dependents AS D ON D.PersonsID = P.PersonsID
					INNER JOIN PersonCoverage AS PC on P.PersonsID = PC.PersonsID
					INNER JOIN DependentCoverage AS DC ON D.DependentsID = DC.DependentsID
												AND DC.PersonsCoverageID = DC.PersonsCoverageID
					INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
					INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
		WHERE	O.mapEmployersID = @intEmployersID
		AND		O.mapJobsID = @intJobsID
		AND		D.eeDependentRelationID = 2
		AND		PROD.EmployerKey = '2'
		AND		OPT.OptOutFlag = 0
		AND		DC.CoverageEndDate IS NULL
		AND		P.DeathDate IS NOT NULL
		
		DELETE
		FROM 	DataOutPLICC04GECapital
		WHERE	DNChangeDate = '999'
		
		--Delete the dead Employees out of the DataOut Table that don't have Deps
		DELETE	O
		FROM	DataOutPLICC04GECapital AS O
					INNER JOIN Persons AS P ON P.PersonsID = O.PersonsID
					--LEFT JOIN Dependents AS D ON D.PersonsID = P.PersonsID
		WHERE	O.mapEmployersID = @intEmployersID
		AND		O.mapJobsID = @intJobsID
		--AND		D.eeDependentRelationID = 2
		AND		P.DeathDate IS NOT NULL
		AND		P.PersonsID NOT IN 
					(
					SELECT	D.PersonsID
					FROM	Dependents D
							INNER JOIN Persons DP on D.PersonsID = DP.PersonsID
							INNER JOIN PersonCoverage DPC on DP.PersonsID = DPC.PersonsID
							INNER JOIN DependentCoverage DDC on DPC.PersonsCoverageID = DDC.PersonsCoverageID
															AND D.DependentsID = DDC.DependentsID
							INNER JOIN camProducts PROD ON DPC.ProductsID = PROD.ProductsID
							INNER JOIN camOptions OPT ON DPC.ProductsID = OPT.ProductsID
													AND DPC.OptionsID = OPT.OptionsID
					WHERE	D.PersonsID = P.PersonsID
					AND		D.eeDependentRelationID = 2
					AND		PROD.EmployerKey = '2'
					AND		OPT.OptOutFlag = 0
					AND		DDC.CoverageEndDate IS NULL
					AND		DP.DeathDate IS NOT NULL
					)
		
		
		-- Insert the 'TRMED' records from ArchiveDataOutPLICC04GECapital to DataOutPLICC04GECapital
		INSERT 	INTO DataOutPLICC04GECapital 
		SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				-- [RecordID],
				[PersonsID],
				[LocationName],
				[PayrollCode],
				[eeClassID],
				[Account],
				[LastName],
				[FirstName],
				[MiddleInitial],
				[Sex],
				[DOB],
				[SSN],
				[EffectiveDate],
				[TermDate],
				[RehireDate],
				[CostCode],
				[LocationCode],
				[LBChangeDate],
				[LBClass],
				[DNChangeDate],
				[DNClass],
				[DNOC],
				[WIChangeDate],
				[WIClass],
				[DPChangeDate],
				[DPClass],
				[ArrearsDate],
				[ErrorFlag],
				[ActionFlag] 
		FROM 	ArchiveDataOutPLICC04GECapital
		WHERE	ActionFlag = 'TRMED'


		--Update the TermDate to 1/1/2002 for all people < 1/1/2002
		UPDATE 	GE
		SET		[TermDate] = '1/1/2002'
		FROM 	DataOutPLICC04GECapital AS GE
		WHERE 	GE.mapEmployersID = @intEmployersID
		AND		CAST([TermDate] AS datetime) < '1/1/2002'

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', 112 --20
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112 --20
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', 		112 --20
		
		/*
		exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', '-', NULL
		exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', '-', NULL
		*/
		exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'SSN', '-', NULL


		-- Insert the 'TRMED' records from ArchiveDataOutPLICC04GECapital to HistoryDataOutPLICC04GECapital
		INSERT 	INTO HistoryDataOutPLICC04GECapital 
		SELECT 	* 
		FROM 	ArchiveDataOutPLICC04GECapital
		WHERE	ActionFlag = 'TRMED'


		-- Truncate ArchiveDataOutPLICC04GECapital
		TRUNCATE TABLE ArchiveDataOutPLICC04GECapital


		-- Move the non-terminated records to the Archive Table for next pull
		INSERT 	INTO ArchiveDataOutPLICC04GECapital 
		SELECT 	* 
		FROM 	DataOutPLICC04GECapital
		WHERE	ISNULL(ActionFlag, '') != 'TRMED'
	END
	
/************************************************************************
Update the 'N''s for Items that have Waived Coverage
************************************************************************/
UPDATE	DO
SET		LBClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ISNULL(LBChangeDate,'') != ''
AND		((ISNULL(LBClass,'') = '')
		OR
		(ActionFlag = 'TRMED'))

UPDATE	DO
SET		DNClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ISNULL(DNChangeDate,'') != ''
AND		((ISNULL(DNClass,'') = '' )
		OR
		(ActionFlag = 'TRMED'))

UPDATE	DO
SET		WIClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ISNULL(WIChangeDate,'') != ''
AND		((ISNULL(WIClass,'') = '')
		OR
		(ActionFlag = 'TRMED'))

UPDATE	DO
SET		DPClass = 'N'
FROM	DataOutPLICC04GECapital DO
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ISNULL(DPChangeDate,'') != ''
AND		((ISNULL(DPClass,'') = '')
		OR
		(ActionFlag = 'TRMED'))



/*****************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Effective Date
*****************************************************************************************/
UPDATE 	GE
SET		[TermDate] = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST([TermDate] AS datetime) < '1/1/2002'

UPDATE 	GE
SET		[EffectiveDate] = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST([EffectiveDate] AS datetime) < '1/1/2002'

UPDATE 	GE
SET		LBChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(LBChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		DNChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DNChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		WIChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(WIChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		DPChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DPChangeDate AS datetime) < '1/1/2002'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'RehireDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'LBChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DNChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'WIChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DPChangeDate', 112 --20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'ArrearsDate', 112 --20


--Make sure that all the fields are Upper Case
exec sp_br_JobApplyFunctionToFields @intEmployersID, @intJobsID, 'UPPER'


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
UPDATE OUTPUT FILE NAME
*************************************************************************/
-- Get current file name
UPDATE	mapFileCreator
SET		FileName = 'PHNXELIG.TXT'
FROM	mapFileCreator
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID




go
dba.stagetodbo
go
