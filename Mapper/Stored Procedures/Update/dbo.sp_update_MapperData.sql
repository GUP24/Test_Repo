CREATE PROCEDURE stage.sp_update_MapperData
	@intmapEmployersID	int,
	@intmapJobID		int

/******************************************************************
Purpose :   This stored procedure will update CampusPersonsID, CampusPersonCoverageID, 
			CampusDependentsID, CampusDependentCoveragesID, and CampusBeneficiaryPercentage fields in  Mapper Persons, 
			PersonCoverage, Dependents, DependentCoverage, and BeneficiaryPercentage tables with the values from
			Campus corresponding tables

Inputs  :	@intmapJobID	map job id

Returns :   NONE

Authors :	Hung Bui	Created		08/02/2001
						Modified	08/17/2001
									Added code for BeneficiaryPercentage table
			Hung Bui	Modified	05/06/2002
									Added code to set DI new hires' ClassDate to HireDate
									Added code to set FE new hires' ClassDate to HireDate
			Hung Bui	Modified	05/22/2002
									Added code to set PTEK new hires' ClassDate to HireDate
			Hung Bui	Modified	05/28/2002
									Added code to set new hires's ClassDate to HireDate for all clients
			Hung Bui	Modified	06/12/2002
									Added code for PLIC [49] P01 Weekly Demographic feed [12]
									Set Null OrgDate values to Campus OrgFieldsValues for 2, & 3
									Set Null OrgField values to Campus OrgFieldsValues for 4, & 5
			Hung Bui	Modified	07/24/2002
									Change code for 4.5
			Hung Bui	Modified	07/31/2002
									Added code for new tables
			Hung Bui	Modified	09/10/2002
									Added code for PLIC P01 6.2.4 implementation
									6.2.4	The interface will ignore class changes for any employee who is 
									in a retirement status in Campus and is on this feed in a retirement 
									status.  BAFF Retirement status codes that are used when determining if 
									class code should change are 3, 9 and 12.
			Hung Bui	Modified	09/10/2002
									Added code for PLIC P01 
									Changed Address Change Event Date to be Hire Date for all New Hires else 
									File Creation Date
			Hung Bui	Modified	09/12/2002
									Added code to call sp_ec_UserName_Password
									If Employers.CensusLoadUserFlag is set to one, client is required
									to send in UserName and Password for new employees
			Hung Bui	Modified	10/24/2002
									6.2.3.1	Salary fields for all retirees, eepersonstatus code =3, will not be updated on this field.
									Salary 1 will contain Current Salary
									This salary is used to calculate/display the LTD benefit amount
									Salary 2 will contain Current Plan Year Benefit Salary 
									This salary is used to calculate Retiree Group Life and Weekly Indemnity costs and volumes. 
									Salary 3 will contain Next Year Plan Year Benefit Salary
									This salary is used to calculate Employee Group Life costs and volumes.
			C.Richards	Modified	10/28/2002
									Update Persons Info when the Person Status is 1,2,3
			C.Richards	Modified	1/17/2003
									Added Standard UpdateMapperData to be pulled from mapJobsRegistry
			Hung Bui	Modified	03/12/2003
									Change code for 5.0
			Thuy Bui	01/19/2005	We cannot add a new Spouse if there is already one exist in Campus
			Thuy Bui	02/02/2005	Added PremiumPayment65
			Thuy Bui	02/28/2005	Added code to stamp rehire as 'R'
			R.Collins	10/03/2005	TD #250	- Find Product type 12 records for EC records loaded from the file with a Goal Amount OR a Volume different than Campus
									These records change flag need marked in a special way to signify adding the record into AppPersonCoverage.
									The records will be stamped on the change flag with 'F' for Flex Credit
									
			R.Collins	10/10/2005	TD #190 - BAEDI
									Added code to Mark BAFFInBeneficiaryPercentage as Error if no matching record is found in BeneficiaryCoveragePercents50
									due to a mismatching OptionsID, ProductsID or DependentsID -- Commented out until TD 190 is verified
									
			R.Collins	10/17/2005	TD #294 - BAEDI
									Added code to Mark CampusEOIImport66 as Error if no record is found in Persons50 matching on SSN
									
			R.Collins	12/01/2005	TD #400 - BAEDI
									Do not update Class Date to Hire Date but error out and report error - Moved to EditCheck_BAFF.
									
			R.Collins	12/15/2005	TD #400 - BAEDI
									Moved code and included rehire to call sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate

			Thuy Bui	01/06/2006	Need to mark record on CampusEOIImport66 for EOI_SSN_Mismatch error!
			
			Thuy Bui	04/17/2006	Do not join w/ OptionsID when updating CampusPersonsCoverageID
			
			R.Collins	04/10/2007	TD #2270 (BAEDI) and ITG #52315 
									Added check to update CampusPersonsCoverageID with AppPersonCoverage record
									if it exists and no PersonCoverageRecord Exists (added for VWB loads)
									
			Gopala		06/20/2007	TD #2894 
									Added logic to include Dependents66 table
									
			R. Collins	10/16/2008	TD #3127
									Added logic to include Persons66 table
									
			Gopala		08/06/2009	Updated logic to use ArchiveDataInBAFFPremiumPayment.SSN instead of SSN
									(this was causing "Ambiguous column name 'SSN' " error in the error report
									creation.)
									
			
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varErrorType  			varchar(200)
DECLARE @intInternalReview  	int
DECLARE @intExternalReview 		int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @intErrNo				int
DECLARE @intConfig				int
DECLARE @varSelect				varchar(8000)
DECLARE @cCF					char(1)

DECLARE @vcMsg					varchar(255)
DECLARE @vcSql					varchar(3000)

DECLARE @varSPMapperData	varchar(255)

DECLARE @intmapErrorCodesID 	int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

SET @cCF = 'S'		-- S for Synchronization with Campus


SELECT	@intConfig = mapConfigID
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intmapJobID


/*							
DECLARE	@intmapEmployersID 		int,
		@intmapJobID 			int,
		@intFileLoadLogID		int,
		@varLSPrefix			varchar(500),
		@intNextYearMode		int,
		@intCampusEmployersID	int

SELECT	@intmapEmployersID 		= 49,
		@intmapJobID 			= 12,
		@intFileLoadLogID 		= -1,
		@varLSPrefix 			= '[10.25.146.10].[V50_Campus].[dbo].',
		@intNextYearMode 		= 0,
		@intCampusEmployersID 	= 4
*/


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
/*
exec sp_get_Job_Prefs	@intmapEmployersID, 
						@intmapJobID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 2
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
/*
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intmapEmployersID, 
											@intmapJobID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 3
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
/*
exec sp_Util_AddLinkedServer_WithReturn @intmapEmployersID,
										@intmapJobID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 5
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
/*
exec sp_get_BAFF_CampusConfigTables		@intmapEmployersID, 
										@intmapJobID,
										@varLSPrefix,
										@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 6
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
/*
exec sp_get_BAFF_Standard_Tables		@intmapEmployersID, 
										@intmapJobID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID
*/


/*************************************************************************
SYNCHRONIZE CAMPUS ID
*************************************************************************/
UPDATE 	P
SET 	[CampusPersonsID] 	= 	CP.[PersonsID], 
		[ChangeFlag] 		= 	
			CASE
				WHEN P.[ChangeFlag] IS NULL THEN @cCF
				ELSE P.[ChangeFlag]
			END,
		[UserName]			=	CP.[UserName],
		[LogonID]			=	CP.[LogonID]
FROM 	Persons50 AS P 
		INNER JOIN PersonsCampus AS CP 	ON 	P.[mapJobsID] 	= 	CP.[mapJobsID]
										AND	P.[SSN] 		= 	CP.SSN
WHERE 	P.[mapJobsID] 	= @intmapJobID
AND		(
			P.[ChangeFlag]		IS NULL	OR
			P.[CampusPersonsID]	IS NULL	
		)


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 1

		GOTO ERRORHANDLER
	END



/*************************************************************************
TD #3127
SYNCHRONIZE CAMPUS ID - Persons66
*************************************************************************/
UPDATE 	P
SET 	[CampusPersonsID] 	= 	CP.[PersonsID], 
		[ChangeFlag] 		= 	
			CASE
				WHEN P.[ChangeFlag] IS NULL THEN @cCF
				ELSE P.[ChangeFlag]
			END,
		[UserName]			=	CP.[UserName],
		[LogonID]			=	CP.[LogonID]
FROM 	Persons66 AS P 
		INNER JOIN PersonsCampus AS CP 	ON 	P.[mapJobsID] 	= 	CP.[mapJobsID]
										AND	P.[SSN] 		= 	CP.SSN
WHERE 	P.[mapJobsID] 	= @intmapJobID
AND		(
			P.[ChangeFlag]		IS NULL	OR
			P.[CampusPersonsID]	IS NULL	
		)


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 1

		GOTO ERRORHANDLER
	END




UPDATE	PC
SET		CampusPersonsID = 	P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
		INNER JOIN AppPersonCoverage50 AS PC 	ON 	PC.mapJobsID 	= 	P.mapJobsID
												AND PC.PersonsID 	= 	P.PersonsID
WHERE	P.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 2

		GOTO ERRORHANDLER
	END


UPDATE	PPC
SET		CampusPersonsID = 	P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
		INNER JOIN PendingPersCoverage50 AS PPC ON 	PPC.mapJobsID = P.mapJobsID
												AND PPC.PersonsID = P.PersonsID
WHERE	P.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 13

		GOTO ERRORHANDLER
	END


UPDATE	NYSAL
SET		CampusPersonsID = 	P.[CampusPersonsID],
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
		INNER JOIN NextYearSalaries50 AS NYSAL	ON 	NYSAL.[mapJobsID] = P.[mapJobsID]
												AND NYSAL.[PersonsID] = P.[PersonsID]
WHERE	P.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 30

		GOTO ERRORHANDLER
	END


UPDATE	PA
SET		CampusPersonsID = 	P.[CampusPersonsID],
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
		INNER JOIN PersonAdditionalInfo50 AS PA	ON 	PA.[mapJobsID] = P.[mapJobsID]
												AND PA.[PersonsID] = P.[PersonsID]
WHERE	P.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 31

		GOTO ERRORHANDLER
	END


UPDATE	Dependents50
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
			INNER JOIN Dependents50 AS D 	ON 	D.mapJobsID = P.mapJobsID
											AND D.PersonsID = P.PersonsID
WHERE	P.mapJobsID = @intmapJobID	

--TD #2894
UPDATE	Dependents66
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
			INNER JOIN Dependents66 AS D 	ON 	D.mapJobsID = P.mapJobsID
											AND D.PersonsID = P.PersonsID
WHERE	P.mapJobsID = @intmapJobID	


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 3

		GOTO ERRORHANDLER
	END


UPDATE 	PC
SET 	CampusPersonsCoverageID = PCC.PersonsCoverageID, 
		[ChangeFlag] 	= 	@cCF
FROM 	AppPersonCoverage50 AS PC 
		INNER JOIN PersonCoverageCampus AS PCC 	ON 	PC.mapJobsID 		= 	PCC.mapJobsID
												AND PC.CampusPersonsID 	= 	PCC.PersonsID
												AND PC.ProductsID 		= 	PCC.ProductsID
												-- AND PC.OptionsID 		= 	PCC.OptionsID
WHERE 	PC.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 4

		GOTO ERRORHANDLER
	END

-- ITG #52315
-- Added check to update CampusPersonsCoverageID with AppPersonCoverage record
-- if it exists and no PersonCoverageRecord Exists (added for VWB loads)

UPDATE 	PC
SET 	CampusPersonsCoverageID = PCC.PersonsCoverageID, 
		[ChangeFlag] 	= 	@cCF
FROM 	AppPersonCoverage50 AS PC 
		INNER JOIN AppPersonCoverageCampus AS PCC 	ON 	PC.mapJobsID 		= 	PCC.mapJobsID
													AND PC.CampusPersonsID 	= 	PCC.PersonsID
													AND PC.ProductsID 		= 	PCC.ProductsID
													-- AND PC.OptionsID 		= 	PCC.OptionsID
WHERE 	PC.mapJobsID = @intmapJobID




UPDATE 	PC
SET 	CampusPersonsCoverageID = APC.CampusPersonsCoverageID, 
		[ChangeFlag] 	= 	@cCF
FROM 	PendingPersCoverage50 AS PC 
		INNER JOIN AppPersonCoverage50 AS APC 	ON 	APC.mapJobsID 			= 	PC.mapJobsID
												AND APC.PersonsCoverageID 	= 	PC.PersonsCoverageID
WHERE 	PC.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 14

		GOTO ERRORHANDLER
	END


-- Get Campus DependentsID based on matching Dependents GUID
UPDATE 	D
SET 	[CampusDependentsID] = CD.[DependentsID], 
		[ChangeFlag] 	= 	@cCF
FROM 	Dependents50 AS D 
		INNER JOIN DependentsCampus AS CD 		ON 	D.mapJobsID 		= CD.mapJobsID
												AND D.[CampusPersonsID] = CD.[PersonsID]
												AND	D.[MapperID] 		= CD.[MapperID]
WHERE 	D.[mapJobsID] = @intmapJobID
AND		D.[MapperID] IS NOT NULL
	

IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 27

		GOTO ERRORHANDLER
	END


-- Get Campus DependentsID based on matching Dependents SSN
UPDATE 	D
SET 	CampusDependentsID = CD.DependentsID, 
		[ChangeFlag] 	= 	@cCF
FROM 	Dependents50 AS D 
		INNER JOIN DependentsCampus AS CD 		ON	D.mapJobsID 		= 	CD.mapJobsID
												AND D.CampusPersonsID 	= 	CD.PersonsID
												AND ISNULL(D.SSN, '') 	= 	ISNULL(CD.SSN, '')
WHERE 	D.mapJobsID = @intmapJobID
AND		D.CampusDependentsID IS NULL
AND		D.SSN IS NOT NULL
	

IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 5

		GOTO ERRORHANDLER
	END


UPDATE 	D
SET 	CampusDependentsID = CD.DependentsID, 
		[ChangeFlag] 	= 	@cCF
FROM 	Dependents50 AS D 
		INNER JOIN DependentsCampus AS CD 		ON 	D.mapJobsID 				= 	CD.mapJobsID
												AND D.CampusPersonsID 			= 	CD.PersonsID
												AND ISNULL(D.DateOfBirth, '') 	= 	ISNULL(CD.DateOfBirth, '')
												AND ISNULL(D.FirstName, '') 	= 	ISNULL(CD.FirstName, '')
												AND ISNULL(D.LastName, '') 		= 	ISNULL(CD.LastName, '')
WHERE 	D.mapJobsID = @intmapJobID
AND 	D.CampusDependentsID IS NULL
AND 	D.SSN IS NULL
AND 	D.DateOfBirth IS NOT NULL
	

IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 11

		GOTO ERRORHANDLER
	END


-- Get Campus DependentsID based on matching Dependents FirstName and LastName 
UPDATE 	D
SET 	CampusDependentsID = CD.DependentsID, 
		[ChangeFlag] 	= 	@cCF
FROM 	Dependents50 AS D 
		INNER JOIN DependentsCampus AS CD 		ON 	D.mapJobsID 			= 	CD.mapJobsID
												AND D.CampusPersonsID 		= 	CD.PersonsID
												AND ISNULL(D.FirstName, '') = 	ISNULL(CD.FirstName, '')
												AND ISNULL(D.LastName, '') 	= 	ISNULL(CD.LastName, '')
WHERE 	D.mapJobsID = @intmapJobID
AND 	D.CampusDependentsID IS NULL
AND 	D.SSN IS NULL
AND 	D.DateOfBirth IS NULL


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 12

		GOTO ERRORHANDLER
	END


UPDATE	DC
SET		CampusDependentsID = D.CampusDependentsID,
		[ChangeFlag] 	= 	@cCF
FROM	Dependents50 AS D
		INNER JOIN AppDependentCoverage50 AS DC ON 	DC.mapJobsID 	= 	D.mapJobsID
												AND DC.DependentsID = 	D.DependentsID
WHERE	D.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 6

		GOTO ERRORHANDLER
	END


UPDATE	DA
SET		CampusDependentsID = D.[CampusDependentsID],
		[ChangeFlag] 	= 	@cCF
FROM	Dependents50 AS D
		INNER JOIN DependentsAdditionalInfo50 AS DA	ON	DA.[mapJobsID] = D.[mapJobsID]
													AND DA.[DependentsID] = D.[DependentsID]
WHERE	D.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 27

		GOTO ERRORHANDLER
	END


UPDATE	DC
SET		CampusPersonsCoverageID = PC.CampusPersonsCoverageID,
		[ChangeFlag] 	= 	@cCF
FROM	AppPersonCoverage50 AS PC
		INNER JOIN Dependents50 AS D 			ON 	PC.mapJobsID 			= 	D.mapJobsID 
												AND PC.PersonsID 			= 	D.PersonsID
		INNER JOIN AppDependentCoverage50 AS DC ON 	DC.mapJobsID 			= 	D.mapJobsID 
												AND DC.DependentsID 		= 	D.DependentsID
												AND DC.PersonsCoverageID 	= 	PC.PersonsCoverageID
WHERE	PC.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 7

		GOTO ERRORHANDLER
	END


UPDATE	DCOB
SET		CampusPersonsID = D.[CampusPersonsID],
		CampusDependentsID = D.[CampusDependentsID],
		[ChangeFlag] 	= 	@cCF
FROM	Dependents50 AS D
		INNER JOIN DependentCOBCoverage50 AS DCOB	ON 	DCOB.[mapJobsID] 	= 	D.[mapJobsID]
													AND DCOB.[PersonsID] 	= 	D.[PersonsID]
													AND DCOB.[DependentsID] = 	D.[DependentsID]
WHERE	D.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 28

		GOTO ERRORHANDLER
	END


UPDATE	DCOB
SET		CampusPersonCOBCoverageID = DCOB.[PersonCOBCoverageID],
		[ChangeFlag] 	= 	@cCF
FROM	DependentCOBCoverage50 AS DCOB
		INNER JOIN DependentCOBCoverageCampus AS CDCOB	ON 	CDCOB.[mapJobsID] 		= 	DCOB.[mapJobsID]
														AND CDCOB.[PersonsID] 		= 	CAST(ISNULL(DCOB.[CampusPersonsID], '0') AS int)
														AND CDCOB.[DependentsID] 	= 	CAST(ISNULL(DCOB.[CampusDependentsID], '0') AS int)
WHERE	DCOB.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 29

		GOTO ERRORHANDLER
	END


UPDATE	BP
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	Persons50 AS P
		INNER JOIN BeneficiaryCoveragePercents50 AS BP 	ON 	BP.mapJobsID = P.mapJobsID 
														AND BP.PersonsID = P.PersonsID
WHERE	P.mapJobsID = @intmapJobID


UPDATE	BP
SET		CampusDependentsID = D.CampusDependentsID,
		[ChangeFlag] 	= 	@cCF
FROM	Dependents50 AS D
		INNER JOIN BeneficiaryCoveragePercents50 AS BP 	ON 	BP.mapJobsID 	= 	D.mapJobsID 
														AND BP.DependentsID = 	D.DependentsID
WHERE	D.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 8

		GOTO ERRORHANDLER
	END


UPDATE 	DC
SET 	CampusDependentCoveragesID = CDC.DependentCoveragesID, 
		[ChangeFlag] 	= 	@cCF
FROM 	AppDependentCoverage50 AS DC 
		INNER JOIN DependentCoverageCampus AS CDC 		ON 	DC.CampusDependentsID 		= 	CDC.DependentsID
														AND DC.CampusPersonsCoverageID 	= 	CDC.PersonsCoverageID
WHERE 	DC.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 9

		GOTO ERRORHANDLER
	END


	
-- HTB CODECHANGE 20020528
-- Update ClassDate to HireDate for new hires

-- TD #400 - Do not update Class Date to Hire Date but error out and report error
/*
-- Previous code HTB CODECHANGE 20020528
UPDATE	P
SET		ClassDate = HireDate
FROM	Persons50 AS P
WHERE	mapJobsID = @intmapJobID
AND		CampusPersonsID IS Null
-- End HTB CODECHANGE 20020528
*/


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 15

		GOTO ERRORHANDLER
	END


UPDATE	SI
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonSalaryIllustration50 AS SI
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = SI.mapJobsID
											AND P.PersonsID = SI.PersonsID
WHERE	SI.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 16

		GOTO ERRORHANDLER
	END


UPDATE	COB
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonCOBCoverage50 AS COB
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = COB.mapJobsID
											AND P.PersonsID = COB.PersonsID
WHERE	COB.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 17

		GOTO ERRORHANDLER
	END


UPDATE	IV
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonInfoValue50 AS IV
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = IV.mapJobsID
											AND P.PersonsID = IV.PersonsID
WHERE	IV.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 18

		GOTO ERRORHANDLER
	END


UPDATE	ODV
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonOrgDateValue50 AS ODV
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = ODV.mapJobsID
											AND P.PersonsID = ODV.PersonsID
WHERE	ODV.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 19

		GOTO ERRORHANDLER
	END


UPDATE	OV
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonOrgValue50 AS OV
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = OV.mapJobsID
											AND P.PersonsID = OV.PersonsID
WHERE	OV.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 20

		GOTO ERRORHANDLER
	END


UPDATE	SV
SET		CampusPersonsID = P.CampusPersonsID,
		[ChangeFlag] 	= 	@cCF
FROM	PersonSalaryValue50 AS SV
		INNER JOIN Persons50 AS P			ON 	P.mapJobsID = SV.mapJobsID
											AND P.PersonsID = SV.PersonsID
WHERE	SV.mapJobsID = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 21

		GOTO ERRORHANDLER
	END


UPDATE 	PP
SET 	[CampusPersonsID] 	= 	CP.[PersonsID],
		[ChangeFlag] 		= 	@cCF
FROM 	PremiumPayment65 AS PP
		INNER JOIN DataInBAFFPremiumPayment AS BPP	ON	BPP.[mapJobsID]		=	PP.[mapJobsID]
													AND	BPP.[RecordID]		=	PP.[PersonsID]
		INNER JOIN camEmployers AS E				ON	E.[EmployerKey]		=	CAST(PP.[mapEmployersID] AS varchar)
		INNER JOIN PersonsCampus AS CP 				ON 	CP.[mapJobsID] 		= 	BPP.[mapJobsID]
													AND CP.[EmployersID]	=	E.[EmployersID]
													AND	CP.[SSN] 			= 	BPP.[SSN]
WHERE 	PP.[mapJobsID] = @intmapJobID


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 32

		GOTO ERRORHANDLER
	END


EXEC 	sp_ec_UserName_Password @intmapEmployersID, @intmapJobID, 'BAFFInEmployees'


IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 24

		GOTO ERRORHANDLER
	END


UPDATE	MP
SET		[ChangeFlag] = 'R'
FROM	Persons50 AS MP
		INNER JOIN PersonsCampus AS CP	ON	CP.[mapJobsID]			=	MP.[mapJobsID]
										AND	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	IN	(1, 3, 5, 9, 13, 15, 16)
WHERE	MP.[mapJobsID] = @intmapJobID
AND		MP.[eePersonStatusID] = 14

-- TD#3127
UPDATE	MP
SET		[ChangeFlag] = 'R'
FROM	Persons66 AS MP
		INNER JOIN PersonsCampus AS CP	ON	CP.[mapJobsID]			=	MP.[mapJobsID]
										AND	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	IN	(1, 3, 5, 9, 13, 15, 16)
WHERE	MP.[mapJobsID] = @intmapJobID
AND		MP.[eePersonStatusID] = 14

-- HTB CODECHANGE 20020612
-- Update Null OrgFieldsValues to Campus OrgFieldsValues 
-- Customization for PLIC P01 Weekly Demographic job
IF @intmapEmployersID = 49
	BEGIN
		exec sp_update_Mapper_Data_PLIC	@intmapEmployersID, @intmapJobID

		IF @@ERROR !=0
			BEGIN
				SET @intErrNo = 22

				GOTO ERRORHANDLER
			END
	END
	
-- HTB CODECHANGE 20020812
IF @intmapEmployersID = 17 AND @intmapJobID = 217
	BEGIN
		UPDATE	P
		SET		HireDate = CP.HireDate
		FROM	Persons50 AS P
					INNER JOIN PersonsCampus AS CP 	ON 	CP.mapJobsID = P.mapJobsID
													AND	CP.PersonsID = P.CampusPersonsID
		WHERE	P.mapJobsID = @intmapJobID
		AND		P.CampusPersonsID IS Not Null			-- Existing records only
		AND		P.CampusPersonsID NOT IN
				(
					SELECT	P.CampusPersonsID
					FROM	Persons50 AS P
								INNER JOIN PersonsCampus AS CP ON 	CP.mapJobsID = P.mapJobsID
																AND	CP.PersonsID = P.CampusPersonsID
					WHERE	P.mapJobsID = @intmapJobID
					AND		P.CampusPersonsID IS Not Null			-- Existing records only
					AND		CP.eePersonStatusID = 1					-- Terminated
					AND		P.eePersonStatusID = 14					-- Active
				)

		IF @@ERROR !=0
			BEGIN
				SET @intErrNo = 23

				GOTO ERRORHANDLER
			END
	END


/*************************************************************************
		TNB 20050119 CODECHANGE
		We cannot add a new Spouse if there is already one exist in Campus
*************************************************************************/
UPDATE	D
SET		[ChangeFlag] = 'E'
FROM	Dependents50 AS D
		INNER JOIN DependentsCampus AS DC	ON	DC.[mapJobsID]				=	D.[mapJobsID]
											AND	DC.[PersonsID]				=	D.[CampusPersonsID]
											AND	DC.[eeDependentRelationID] 	= 	2							--	a spouse
WHERE	D.[mapJobsID] 				= 	@intmapJobID
AND		D.[CampusPersonsID] 		IS 	NOT NULL			
AND		D.[CampusDependentsID] 		IS 	NULL				-- 	a new record
AND		D.[eeDependentRelationID] 	= 	2					--	a spouse


SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Only_One_Spouse_Allowed'


UPDATE	BD
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Dependents50 AS D
		INNER JOIN BAFFInDependents AS BD	ON	BD.[mapJobsID]		=	D.[mapJobsID]
											AND	BD.[DependentsID] 	= 	D.[DependentsID]
WHERE	D.[mapJobsID] 	= 	@intmapJobID
AND		D.[ChangeFlag] 	= 	'E'


INSERT INTO mapErrors 
	
SELECT 	@intmapJobID, 
		@intmapErrorCodesID, 
		D.RecordID, 
		'DependentRelationID', 
		'BAFFInDependents', 
		Null, 
		@cErrorTypeDflt, 
		@iInternalReviewDflt,
		@iExternalReviewDflt
FROM	BAFFInDependents D
WHERE 	[mapJobsID] = @intmapJobID
AND		[ErrorFlag] = @intmapErrorCodesID


/*
DELETE
FROM	Dependents50
WHERE	[mapJobsID] 	= 	@intmapJobID
AND		[ChangeFlag] 	= 	'E'
*/


/*************************************************************************
		Rehire
*************************************************************************/
-- Persons50
UPDATE	MP
SET		[ChangeFlag] = 'R'
FROM	Persons50 AS MP
		INNER JOIN PersonsCampus AS CP	ON	CP.[mapJobsID]			=	MP.[mapJobsID]
										AND	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	IN	(1, 3, 5, 9, 13, 15, 16)
WHERE	MP.[mapJobsID] = @intmapJobID
AND		MP.[eePersonStatusID] = 14

-- TD #3127
-- Persons66
UPDATE	MP
SET		[ChangeFlag] = 'R'
FROM	Persons66 AS MP
		INNER JOIN PersonsCampus AS CP	ON	CP.[mapJobsID]			=	MP.[mapJobsID]
										AND	CP.[PersonsID]			=	ISNULL(MP.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	IN	(1, 3, 5, 9, 13, 15, 16)
WHERE	MP.[mapJobsID] = @intmapJobID
AND		MP.[eePersonStatusID] = 14


-- PersonAdditionalInfo50
UPDATE	tn
SET		[ChangeFlag] = MP.[ChangeFlag]
FROM	PersonAdditionalInfo50 AS tn
		INNER JOIN Persons50 AS MP	ON	MP.[mapJobsID]	=	tn.[mapJobsID]
									AND	MP.[PersonsID]	=	tn.[PersonsID]
									AND	MP.[ChangeFlag]	=	'R'
WHERE	tn.[mapJobsID] = @intmapJobID


-- PersonInfoValue50
UPDATE	tn
SET		[ChangeFlag] = MP.[ChangeFlag]
FROM	PersonInfoValue50 AS tn
		INNER JOIN Persons50 AS MP	ON	MP.[mapJobsID]	=	tn.[mapJobsID]
									AND	MP.[PersonsID]	=	tn.[PersonsID]
									AND	MP.[ChangeFlag]	=	'R'
WHERE	tn.[mapJobsID] = @intmapJobID


-- PersonOrgDateValue50
UPDATE	tn
SET		[ChangeFlag] = MP.[ChangeFlag]
FROM	PersonOrgDateValue50 AS tn
		INNER JOIN Persons50 AS MP	ON	MP.[mapJobsID]	=	tn.[mapJobsID]
									AND	MP.[PersonsID]	=	tn.[PersonsID]
									AND	MP.[ChangeFlag]	=	'R'
WHERE	tn.[mapJobsID] = @intmapJobID


-- PersonOrgValue50
UPDATE	tn
SET		[ChangeFlag] = MP.[ChangeFlag]
FROM	PersonOrgValue50 AS tn
		INNER JOIN Persons50 AS MP	ON	MP.[mapJobsID]	=	tn.[mapJobsID]
									AND	MP.[PersonsID]	=	tn.[PersonsID]
									AND	MP.[ChangeFlag]	=	'R'
WHERE	tn.[mapJobsID] = @intmapJobID


-- PersonSalaryValue50
UPDATE	tn
SET		[ChangeFlag] = MP.[ChangeFlag]
FROM	PersonSalaryValue50 AS tn
		INNER JOIN Persons50 AS MP	ON	MP.[mapJobsID]	=	tn.[mapJobsID]
									AND	MP.[PersonsID]	=	tn.[PersonsID]
									AND	MP.[ChangeFlag]	=	'R'
WHERE	tn.[mapJobsID] = @intmapJobID


/*************************************************************************
		PremiumPayment
*************************************************************************/
IF @intConfig >= 6
	BEGIN
		SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_PremiumPayment'


		UPDATE	PP
		SET		[ChangeFlag] = 'E'
		FROM	PremiumPayment65 AS PP
		WHERE	PP.[mapJobsID] 			= 	@intmapJobID
		AND		PP.[CampusPersonsID] 	IS 	NULL			


		UPDATE	BPP
		SET		[ErrorFlag] = @intmapErrorCodesID
		FROM	PremiumPayment65 AS PP
				INNER JOIN DataInBAFFPremiumPayment AS BPP	ON	BPP.[mapJobsID]	=	PP.[mapJobsID]
															AND	BPP.[RecordID]	=	PP.[PersonsID]
		WHERE	PP.[mapJobsID] 	= 	@intmapJobID
		AND		PP.[ChangeFlag] 	= 	'E'


		INSERT INTO mapErrors 

--Modified 8/6/2009 BSG
		SELECT 	@intmapJobID, 
				@intmapErrorCodesID, 
				BPP.RecordID, 
				'ArchiveDataInBAFFPremiumPayment.SSN', 
				'DataInBAFFPremiumPayment', 
				Null, 
				@cErrorTypeDflt, 
				@iInternalReviewDflt,
				@iExternalReviewDflt
		FROM	DataInBAFFPremiumPayment AS BPP
		WHERE 	BPP.[mapJobsID] = @intmapJobID
		AND		BPP.[ErrorFlag] = @intmapErrorCodesID
	END

	
/***********************************************************************************************
 	10/3/2005	Richard Collins	 	TD #250	(BAEDI)
 	Find Product type 12 records for EC records loaded from the file with a Goal Amount OR a Volume different than Campus
 	These records change flag need marked in a special way to signify adding the record into AppPersonCoverage.
 	Persons50
***********************************************************************************************/

UPDATE	PC
SET		[ChangeFlag] = 'F'
FROM 	AppPersonCoverage50 AS PC 
		INNER JOIN PersonCoverageCampus AS PCC 	ON 	PC.[mapJobsID] 			= 	PCC.[mapJobsID]
												AND PC.[CampusPersonsID]	= 	PCC.[PersonsID]
												AND PC.[ProductsID] 		= 	PCC.[ProductsID]
												AND PC.[OptionsID] 			= 	PCC.[OptionsID]
												AND	
													(
															PCC.[GoalAmount] != PC.[GoalAmount]
														OR
															PCC.[Volume] 	!= PC.[Volume]
													)
		INNER JOIN	camProducts AS PROD 		ON	PROD.[ProductsID]		=	PCC.[ProductsID]
												AND	PROD.[eeProductTypeID] 	= 	12
WHERE	PC.[mapJobsID] = @intmapJobID

/***********************************************************************************************
 	10/10/2005	Richard Collins	 	TD #190	(BAEDI)
 	Added code to Mark BAFFInBeneficiaryPercentage as Error if no matching record is found in BeneficiaryCoveragePercents50
	due to a mismatching OptionsID, ProductsID or DependentsID
***********************************************************************************************/
	
--Mark records without a match in BeneficiaryCoveragePercents50 as an Error and insert a record into the mapErrors table


/***********************************************************************************************
	OptionsID mismatch
***********************************************************************************************/
/*
SELECT  @intmapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'BP_OptionsIDMismatch'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
'
UPDATE  BBP
SET 	BBP.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
FROM 		BAFFInBeneficiaryPercentage BBP
LEFT JOIN	BeneficiaryCoveragePercents50 BCP	ON	BBP.DependentsID 	= BCP.DependentsID
												AND BBP.ProductsID 		= BCP.ProductsID
INNER JOIN 	BAFFInDependents AS D 				ON 	D.Dependentsid 		= BBP.Dependentsid 
INNER JOIN 	BAFFInEmployeeCoverage EC 			ON 	EC.SSN 				= D.EmployeeSSN 
												AND EC.ProductsID 		= BBP.ProductsID
WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
AND		BCP.CampusPersonsID IS NULL
AND 	BBP.OptionsID != EC.OptionsID
'

EXEC (@varSelect)

SET @varSelect = 	
'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intmapJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', BBP.RecordID, ''OptionsID'', ''BAFFInBeneficiaryPercentage'', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 		BAFFInBeneficiaryPercentage BBP
	LEFT JOIN	BeneficiaryCoveragePercents50 BCP	ON	BBP.DependentsID 	= BCP.DependentsID
													AND BBP.ProductsID 		= BCP.ProductsID
	INNER JOIN 	BAFFInDependents AS D 				ON 	D.Dependentsid 		= BBP.Dependentsid 
	INNER JOIN 	BAFFInEmployeeCoverage EC 			ON 	EC.SSN 				= D.EmployeeSSN 
													AND EC.Productsid 		= BBP.Productsid 
	WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
	AND		BCP.CampusPersonsID IS NULL
	AND 	BBP.OptionsID != EC.OptionsID
'

EXEC (@varSelect)

*/

/***********************************************************************************************
	DependentsID mismatch
***********************************************************************************************/
/*
SELECT  @intmapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'BP_DependentsIDMismatch'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
'
UPDATE  BBP
SET 	BBP.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
FROM 		BAFFInBeneficiaryPercentage BBP
LEFT JOIN	BeneficiaryCoveragePercents50 BCP	ON	BBP.DependentsID 	= BCP.DependentsID
												AND BBP.ProductsID 		= BCP.ProductsID
LEFT JOIN 	BAFFInDependents AS D 				ON 	D.Dependentsid 		= BBP.Dependentsid 
WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
AND		BCP.CampusPersonsID IS NULL
AND 	ISNULL(D.[DependentsID],'''') != ISNULL(BBP.[DependentsID],'''')
'

-- PRINT @varSelect
EXEC (@varSelect)

SET @varSelect = 
	'
	INSERT 	INTO DataOrphanRecord
	SELECT 		mapJobsID = ' +  CAST(@intmapJobID AS varchar) + ', 
				TableRecordID = BBP.DependentsID, 
				RecordType = ''BP'', 
				SSN = Null, 
				DependentsID = BBP.DependentsID
	FROM 		BAFFInBeneficiaryPercentage BBP
	LEFT JOIN	BeneficiaryCoveragePercents50 BCP	ON	BBP.DependentsID 	= BCP.DependentsID
													AND BBP.ProductsID 		= BCP.ProductsID
	LEFT JOIN 	BAFFInDependents AS D 				ON 	D.Dependentsid 		= BBP.Dependentsid 
	WHERE 		BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
	AND			BCP.CampusPersonsID IS NULL
	AND 		ISNULL(D.[DependentsID],'''') != ISNULL(BBP.[DependentsID],'''')
	'

-- PRINT @varSelect
EXEC(@varSelect)

SET @varSelect = 	
'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intmapJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', DO.RecordID, ''DependentsID'', ''DataOrphanRecord'', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 		BAFFInBeneficiaryPercentage BBP
	LEFT JOIN	BeneficiaryCoveragePercents50 BCP	ON	BBP.DependentsID 	= 	BCP.DependentsID
													AND BBP.ProductsID 		= 	BCP.ProductsID
	LEFT JOIN 	BAFFInDependents AS D 				ON 	D.Dependentsid 		=	BBP.Dependentsid
	INNER JOIN	DataOrphanRecord AS DO				ON	DO.[DependentsID] 	=	BBP.DependentsID
													AND DO.[mapJobsID] 		= 	BBP.[mapJobsID]
													AND DO.[RecordType] 	= 	BBP.RecordType 
	WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
	AND		BCP.CampusPersonsID IS NULL
	AND 	ISNULL(D.[DependentsID],'''') != ISNULL(BBP.[DependentsID],'''')
'

EXEC (@varSelect)

*/
/***********************************************************************************************
	ProductsID
***********************************************************************************************/
/*
CREATE TABLE #MissingDependents

(  DependentsID  int)

INSERT INTO #MissingDependents

--	SELECT 	BBP.DependentsID
--	FROM 	BAFFInBeneficiaryPercentage BBP
--			LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
--	    													AND	BBP.ProductsID 		= 	BCP.ProductsID
--	    	INNER JOIN 	BAFFInDependents AS d 				ON 	D.Dependentsid 		=	BBP.Dependentsid 
--			INNER JOIN 	BAFFInEmployeeCoverage ec 			ON 	EC.SSN 				=	D.EmployeeSSN 
--															AND EC.Productsid 		= 	BBP.Productsid 
--	WHERE	BBP.mapJobsID = @intmapJobID
--	AND 	BCP.CampusPersonsID IS NULL
--	AND 	BBP.OptionsID != EC.OptionsID
--	
--	
--	UNION
--	
--	SELECT 	BBP.DependentsID
--	FROM 	BAFFInBeneficiaryPercentage BBP
--			LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
--	    													AND BBP.ProductsID 		=	BCP.ProductsID
--	    	LEFT JOIN 	BAFFInDependents AS d 				ON 	d.Dependentsid 		= 	BBP.Dependentsid 
--	    	
--	WHERE 	BBP.mapJobsID = @intmapJobID
--	AND		BCP.CampusPersonsID IS NULL
--	AND 	ISNULL(d.Dependentsid,'') != ISNULL(bbp.Dependentsid,'')


	SELECT 	BBP.DependentsID
	FROM 	BAFFInBeneficiaryPercentage BBP
			LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
	WHERE	BBP.mapJobsID = @intmapJobID
	AND 	BCP.CampusPersonsID IS NULL
	AND		BBP.ErrorFlag IS NULL
	AND		BBP.ProductsID != BCP.ProductsID
	


SELECT  @intmapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'BP_ProductsIDMismatch'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

--SET @varSelect = 	
--'
--UPDATE  BBP
--SET 	BBP.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
--FROM 	BAFFInBeneficiaryPercentage BBP
--		LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
--  													AND	BBP.ProductsID 		= 	BCP.ProductsID
--		LEFT JOIN	#MissingDependents	MD	 			ON 	BBP.DependentsID 	= 	MD.DependentsID 
--WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
--AND		BCP.CampusPersonsID IS NULL
--AND 	MD.DependentsID IS NULL
--AND		BBP.DependentsID IS NOT NULL
--'

SET @varSelect = 	
'
UPDATE  BBP
SET 	BBP.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
FROM 	BAFFInBeneficiaryPercentage BBP
		LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
AND		BCP.CampusPersonsID IS NULL
AND		BBP.DependentsID IS NOT NULL
AND		BBP.ErrorFlag IS NULL
AND		BBP.ProductsID != BCP.ProductsID
'

EXEC (@varSelect)


--SET @varSelect = 	
--'
--	INSERT INTO mapErrors
--	SELECT 	' + CONVERT(varchar(20), @intmapJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', BBP.RecordID, ''ProductsID'', ''BAFFInBeneficiaryPercentage'', Null, 
--			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
--	FROM 	BAFFInBeneficiaryPercentage BBP
--			LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
--  														AND	BBP.ProductsID 		= 	BCP.ProductsID
--			LEFT JOIN	#MissingDependents	MD	 			ON 	BBP.DependentsID 	= 	MD.DependentsID 
--	WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
--	AND		BCP.CampusPersonsID IS NULL
--	AND 	MD.DependentsID IS NULL
--	AND		BBP.DependentsID IS NOT NULL
--'

SET @varSelect = 	
'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intmapJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', BBP.RecordID, ''ProductsID'', ''BAFFInBeneficiaryPercentage'', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	BAFFInBeneficiaryPercentage BBP
			LEFT JOIN	BeneficiaryCoveragePercents50 BCP 	ON 	BBP.DependentsID 	=	BCP.DependentsID
 	WHERE 	BBP.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
	AND		BCP.CampusPersonsID IS NULL
	AND		BBP.DependentsID IS NOT NULL
	AND		BBP.ErrorFlag IS NULL
	AND		BBP.ProductsID != BCP.ProductsID
'

EXEC (@varSelect)


DROP TABLE #MissingDependents

*/
/*************************************************************************
		TD #294
		Report data orphaned in EOI Import Records where SSN does not match
		TNB 20060106 CODECHANGE Need to mark record in CampusEOIImport66 also
*************************************************************************/
-- DependentsID mismatch
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'EOI_SSN_Mismatch'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
'
UPDATE  	EOI
SET 		[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
FROM 		DataInBAFFEOIImport EOI
			LEFT JOIN	PersonsCampus PC			ON	PC.[SSN]		 	= EOI.[TaxpayerID]
WHERE 		EOI.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
AND 		PC.[SSN] IS NULL
'

-- PRINT @varSelect
EXEC (@varSelect)


SET @varSelect = 	
'
UPDATE  	EOI
SET 		[ChangeFlag] = ''E''
FROM 		CampusEOIImport66 AS EOI
			LEFT JOIN	PersonsCampus PC	ON	PC.[SSN]	= 	EOI.[TaxpayerID]
WHERE 		EOI.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
AND 		PC.[SSN] IS NULL
'

-- PRINT @varSelect
EXEC (@varSelect)


SET @varSelect = 
	'
	INSERT 	INTO DataOrphanRecord
	SELECT 	mapJobsID = ' +  CAST(@intmapJobID AS varchar) + ', 
			TableRecordID = EOI.RecordID, 
			RecordType = ''EO'', 
			SSN = EOI.[TaxpayerID], 
			DependentsID = NULL
	FROM 	DataInBAFFEOIImport EOI
			LEFT JOIN	PersonsCampus PC			ON	PC.[SSN]		 	= EOI.[TaxpayerID]
	WHERE 	EOI.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID) + '
	AND 	PC.[SSN] IS NULL
	'

-- PRINT @varSelect
EXEC(@varSelect)


SET @varSelect = 	
	'
	INSERT 	INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intmapJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', DO.RecordID, ''SSN'', ''DataOrphanRecord'', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	DataInBAFFEOIImport EOI
			INNER JOIN	DataOrphanRecord AS DO	ON	DO.[mapJobsID] 		= 	EOI.[mapJobsID]
												AND DO.[TableRecordID]	=	EOI.[RecordID]
	WHERE 	EOI.[mapJobsID] = ' + CONVERT(varchar(10), @intmapJobID)

-- PRINT @varSelect
EXEC (@varSelect)


/*************************************************************************
		Additional Customization - Allow class change for term
		This replaced InBoundCheckPersonStatusTerm() sp_ec_InBound_Check_PersonStatus_Term
		that was in the BASyncData50.DLL
*************************************************************************/
EXEC 	sp_ec_ClassChange_Term	@intmapEmployersID, @intmapJobID, 'BAFFInEmployees'

IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 24

		GOTO ERRORHANDLER
	END


/*************************************************************************
		Additional Customization - Check Person Status
		This replaced InBoundCheckPersonStatus() sp_ec_InBound_Check_PersonStatus
		that was in the BASyncData50.DLL
*************************************************************************/
EXEC 	sp_ec_InBound_Check_PersonStatus_NEW	@intmapEmployersID, @intmapJobID

IF @@ERROR != 0
	BEGIN
		SET @intErrNo = 33

		GOTO ERRORHANDLER
	END


/*************************************************************************
		Additional Customization
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intmapEmployersID, @intmapJobID, 'sp_update_Mapper_Data',  	@varSPMapperData OUTPUT

IF		@varSPMapperData IS NOT NULL
		BEGIN
		
			SET		@varSPMapperData = 'EXEC ' + @varSPMapperData + ' ' + CAST(@intmapEmployersID as varchar) + ', ' + CAST(@intmapJobID as varchar)
			EXEC 	(@varSPMapperData)

			IF @@ERROR !=0
				BEGIN
					SET @intErrNo = 26

					GOTO ERRORHANDLER
				END
		END

-- TD #400
-- edit check for New Hires & Rehires Class Date = Hire Date
EXEC sp_ec_IllogicalDateCondition_NewHire_ClassDate_HireDate @intmapJobID


	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot update CampusPersonsID field in Persons50 table.' + char(13) + @vcSql

			WHEN 2 THEN 'Cannot update CampusPersonsID field in AppPersonCoverage50 table.' + char(13) + @vcSql

			WHEN 3 THEN 'Cannot update CampusPersonsID field in Dependents50 table.' + char(13) + @vcSql

			WHEN 4 THEN 'Cannot update CampusPersonsCoverageID field in AppPersonCoverage50 table.' + char(13) + @vcSql

			WHEN 5 THEN 'Cannot update CampusDependentsID field in Dependents50 table.' + char(13) + @vcSql

			WHEN 6 THEN 'Cannot update CampusDependentsID field in AppDependentCoverage50 table.' + char(13) + @vcSql

			WHEN 7 THEN 'Cannot update CampusPersonCoverageID field in AppDependentCoverage50 table.' + char(13) + @vcSql

			WHEN 8 THEN 'Cannot update CampusBeneficiaryPercentageID field in BeneficiaryPercentage50 table.' + char(13) + @vcSql

			WHEN 9 THEN 'Cannot update CampusDependentCoveragesID field in AppDependentCoverage table50.' + char(13) + @vcSql

			-- WHEN 10 THEN 'Cannot update CampusBeneficiaryPercentageID field in BeneficiaryPercentage50 table.' + char(13) + @vcSql

			WHEN 11 THEN 'Cannot update CampusDependentsID field in Dependents50 table.' + char(13) + @vcSql

			WHEN 12 THEN 'Cannot update CampusDependentsID field in Dependents50 table.' + char(13) + @vcSql

			WHEN 13 THEN 'Cannot update CampusPersonsID field in PendingPersCoverage50 table.' + char(13) + @vcSql

			WHEN 14 THEN 'Cannot update CampusPersonsCoverageID field in PendingPersCoverage50 table.' + char(13) + @vcSql

			WHEN 15 THEN 'Cannot update ClassDate field to HireDate in Persons50 table.'

			WHEN 16 THEN 'Cannot update CampusPersonsID field in PersonSalaryIllustration50 table.'

			WHEN 17 THEN 'Cannot update CampusPersonsID field in PersonCOBCoverage50 table.'

			WHEN 18 THEN 'Cannot update CampusPersonsID field in PersonInfoValue50 table.'

			WHEN 19 THEN 'Cannot update CampusPersonsID field in PersonOrgDateValue50 table.'

			WHEN 20 THEN 'Cannot update CampusPersonsID field in PersonOrgValue50 table.'

			WHEN 21 THEN 'Cannot update CampusPersonsID field in PersonSalaryValue50 table.'

			WHEN 22 THEN 'Cannot update Null OrgFieldsValues to Campus OrgFieldsValues for PLIC.'

			WHEN 23 THEN 'Cannot update HireDate for Sapient.'

			WHEN 24 THEN 'Error executing sp_ec_UserName_Password.'

			WHEN 25 THEN 'Cannot update the Northside Information'

			WHEN 26 THEN 'Call to mapJobsRegistry Failed Executing sp_update_mapper_data Key'

			WHEN 27 THEN 'Cannot update Campus DependentsID based on matching Dependents GUID'

			WHEN 28 THEN 'Cannot update DependentCOBCoverage50 information.'

			WHEN 29 THEN 'Cannot update DependentCOBCoverage50 CampusPersonCOBCoverageID'

			WHEN 30 THEN 'Cannot update NextYearSalaries50 CampusPersonCOBCoverageID'

			WHEN 31 THEN 'Cannot update PersonAdditionalInfo50 CampusPersonCOBCoverageID'

			WHEN 32 THEN 'Cannot update PremiumPayment65 CampusPersonCOBCoverageID'

			WHEN 33 THEN 'Error executing sp_ec_InBound_Check_PersonStatus_NEW'

			ELSE 'Unknown error occured.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@vcMsg,'')
	RAISERROR(@varMessage, 16, 1)


	RETURN

go
dba.stagetodbo
go
