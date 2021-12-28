CREATE PROCEDURE stage.sp_Interface_Macromedia_P01_Payroll
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	07/21/2003

History:	Thuy Bui				11/01/2004	Created

			Thuy Bui				12/03/2004	Dependent_benef file, there were several blank dependent id. 
												Plese follow this logic
												If Dependents.NameSuffix is not null, then set to NameSuffix
												Else set to
												Dependent Id
												Genl_deduction file, change all the effective date logic to 
												max(Coverage Change Date and Plan Start Date). Sett Deduction ADDL Amount 
												of product id 22 to volume (if product id = 22, then set to volume)
												Health_benefit file, missing Benefit Plan of product id 14 
												("EOL1","EOL2","EOL3"). change all the effective date logic to 
												max(coverage change date and plan start date)
												Life_add_ben file, change the effective logic to be the same as other 
												files.

			Thuy Bui				12/28/2004	For the Open Enrollment file, do not send the record if the employee 
												chooses Opt-out. 
												(Added business rule)
												
												For the on-going file, if the employee changes FSA or Dependent FSA to 
												Opt-out, then send the Opt-out record.
												(No work needed. We always send the latest record)

												3)	General Deduction File now include product id 14 option id 1,2 and 3 
												(Employee Optional Life).
												(Changed to dynamic mapping)

												Change Detection for Product id 14, 16 or 18:
												1.	If the Employee Opt out from Product id 14, 16 or 18, then send the 
													record of the previous deduction code and set the Effective Date to 
													Coverage Change Date of the Opt-Out option minus one day.
												2.	For product id 14, if the option id has changed then send two records. 
													The first record has the deduction code equal to previous deduction 
													code, effective date set to the effective date of the new deduction 
													code minus one day. The second record has the deduction code equal to 
													current deduction code, effective date set to Coverage Change Date of 
													the current deduction code.
												3.	The record of the new deduction code must be reported after the record 
													of the old deduction code.
												4.	Send only current record for other type of changes.

												Change Detection for health_benefit file:
												1.	Domestic Partner record and Dependent Record - filed # 8: If the 
													employee changes the coverage level id from 12,47 or 51 to other 
													coverage level id that are not 12,47 or 51, then send two records. 
													The first record is the record of the previous benefit plan, set the 
													effective date to the effective date of the current benefit plan 
													minus one day, set coverage election to "T". The second record is the 
													record of the current benefit plan, and set the effective date to 
													Coverage Change Date of the current benefit plan, set coverage 
													election to "E".
												2.	Send only current records for other type of changes.
												
			Thuy Bui				01/19/2005	Correct track changes logic. Added ProductBAFFCode to @vcAdditionalClause

			Thuy Bui				01/20/2005	3	Effective Date	set to max(Coverage Change Date and Plan Start Date)
			
			Thuy Bui				02/03/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 2/3/2005: 
												In general deduction file, CC benefit, we only want to send waive only if 
												employee change from elect to waive. If the employee alreay has waive, or 
												don't have this benefit before then select waive, we don't want to include
												waive in the file. for example, we don't want to send EE Id 1181,1914

			Thuy Bui				03/04/2005	DependentBenefit for Domestic partner is incorrect. s/b the same as other
												dependent

			Thuy Bui				05/03/2005	Change Detection for health_benefit file: 
													1) field #7 Coverage Election Date	should use the same logic as 
														field #5 Effective Date.
												
													2) Do not send dependent record for opt out of coverage
			
			Thuy Bui				05/06/2005	Version 2005.05
												Added Product 1 Option 7
												
			Thuy Bui				05/23/2005	Version 2005.07
												Nuchada Prypriroonrojn <nprypiroonrojn>, 5/23/2005: According from email 
												received from Macromedia, please remove dependent_id from column 3 if 
												dependent relation code = domestic partner.

												health_benefit.csv
												If Product id = 1,2, or 3 and Option id = 99 (Waive), then set 
												Benefit Plan = Benefit Plan prior to Waive.

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 62
SET		@intJobsID 		= 557

exec 	[dbo].[sp_Interface_Macromedia_P01_Payroll] 	@intEmployersID, 
														@intJobsID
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 62
	SET 	@intJobsID 			= 557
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
		SET		@intError = 1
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
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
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
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Additional Mapping for health benefit
		Domestic Partner

		Nuchada Prypriroonrojn <nprypiroonrojn>, 5/23/2005: According from email 
		received from Macromedia, please remove dependent_id from column 3 if 
		dependent relation code = domestic partner.
*************************************************************************/
INSERT	INTO DataOutMacromediaP01HealthBen(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeID],
		[DependentBenefit],
		[PlanType],
		[EffectiveDate],
		[CoverageElection],
		[CoverageElectionDate],
		[BenefitPlan],
		[CoverageCode],
		[MapperRecordType],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'E',                                                   -- [RecordType]
				P.[EmployerKey],                                                   -- [EmployeeID]
				NULL,                          							-- [DependentBenefit]
				NULL,                                                     -- [PlanType]
				ISNULL(DC.[CoverageEndDate],
						[dbo].[mapMaxDate](
											CAST(DC.[CoverageChangeDate] AS datetime), 
											CAST(PROD.[ProductPlanStartDate] AS datetime)
											)
						),												-- [EffectiveDate]
				'E',    								-- [CoverageElection]
				ISNULL(DC.[CoverageEndDate],
						[dbo].[mapMaxDate](
											CAST(DC.[CoverageChangeDate] AS datetime), 
											CAST(PROD.[ProductPlanStartDate] AS datetime)
											)
						),												-- [CoverageElectionDate]
				NULL,                                                  -- [BenefitPlan]
				NULL,                                                 -- [CoverageCode]
				'P',                                             -- [MapperRecordType]
				DC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				DC.[CoverageEndDate],                                              -- [CoverageEndDate]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 	AS PC	ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD	ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('1', '2', '3', '14') 			-- Medical, Dental, Vision, Employee Optional Life
				INNER JOIN camOptions 			AS OPT	ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN Dependents50 		AS D	ON 	D.[EmployersID]				=	P.[EmployersID]
														AND	D.[PersonsID] 				= 	P.[PersonsID]
														AND	D.[eeDependentRelationID] 	= 	8							-- Domestic Partner
				INNER JOIN DependentCoverage50 	AS DC	ON 	DC.[EmployersID]			=	D.[EmployersID]
														AND	DC.[DependentsID] 			= 	D.[DependentsID]
														AND	DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		AND		P.[eePersonStatusID] IN (1, 4, 10, 14, 18)				-- Active, Termination, and Leave of Absence
	)


/*************************************************************************
		Additional Mapping for health benefit
		Dependent
*************************************************************************/
INSERT	INTO DataOutMacromediaP01HealthBen(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeID],
		[DependentBenefit],
		[PlanType],
		[EffectiveDate],
		[CoverageElection],
		[CoverageElectionDate],
		[BenefitPlan],
		[CoverageCode],
		[MapperRecordType],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'D',                                                   -- [RecordType]
				P.[EmployerKey],                                                   -- [EmployeeID]
				CASE
					WHEN LEN( RTRIM( LTRIM( ISNULL(D.[NameSuffix], '') ) ) ) = 0 THEN CAST(D.[DependentsID] AS varchar)
					ELSE D.[NameSuffix] 
				END,                          							-- [DependentBenefit]
				NULL,                                                     -- [PlanType]
				ISNULL(DC.[CoverageEndDate],
						[dbo].[mapMaxDate](
											CAST(DC.[CoverageChangeDate] AS datetime), 
											CAST(PROD.[ProductPlanStartDate] AS datetime)
											)
						),												-- [EffectiveDate]
				'E',                                								-- [CoverageElection]
				ISNULL(DC.[CoverageEndDate],
						[dbo].[mapMaxDate](
											CAST(DC.[CoverageChangeDate] AS datetime), 
											CAST(PROD.[ProductPlanStartDate] AS datetime)
											)
						),												-- [CoverageElectionDate]
				NULL,                                                  -- [BenefitPlan]
				NULL,                                                 -- [CoverageCode]
				'D',                                             -- [MapperRecordType]
				DC.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				DC.[CoverageEndDate],                                              -- [CoverageEndDate]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 	AS PC	ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD	ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('1', '2', '3', '14') 			-- Medical, Dental, Vision, Employee Optional Life
				INNER JOIN camOptions 			AS OPT	ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN Dependents50 		AS D	ON 	D.[EmployersID]				=	P.[EmployersID]
														AND	D.[PersonsID] 				= 	P.[PersonsID]
														AND	D.[eeDependentRelationID] 	!= 	8							-- Domestic Partner
				INNER JOIN DependentCoverage50 	AS DC	ON 	DC.[EmployersID]			=	D.[EmployersID]
														AND	DC.[DependentsID] 			= 	D.[DependentsID]
														AND	DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		AND		P.[eePersonStatusID] IN (1, 4, 10, 14, 18)				-- Active, Termination, and Leave of Absence
	)


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Additional CONVERSION
*************************************************************************/
UPDATE	DO
SET		[MaritalStatus] =
			CASE
				WHEN [Relationship] = 'SP' THEN 'M'
				ELSE 'U'
			END
FROM	DataOutMacromediaP01DepBen AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EmployeeContributionAmount] 	= 	'0',
		[AnnualPledge] 					= 	'0'
FROM	DataOutMacromediaP01FSABen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[OptionBAFFCode] = '99'


UPDATE	DO
SET		[DeductionCode] = 
			CASE
				WHEN [ProductBAFFCode] = '30'	AND 	[OptionBAFFCode] = '1' 	THEN 'L'
				WHEN [ProductBAFFCode] = '2' 	AND 	[OptionBAFFCode] = '98'	THEN 'I'
				WHEN [ProductBAFFCode] = '16' 	AND 	[OptionBAFFCode] = '1'	THEN 'SL'
				WHEN [ProductBAFFCode] = '18' 	AND 	[OptionBAFFCode] = '1'	THEN 'CL'
				WHEN [ProductBAFFCode] = '22' 	AND 	[OptionBAFFCode] = '1'	THEN 'CC'
				WHEN [ProductBAFFCode] = '22' 	AND 	[OptionBAFFCode] = '99'	THEN 'CC'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'1' THEN 'EOL1'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'2' THEN 'EOL2'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'3' THEN 'EOL3'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'4' THEN 'EOL1'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'5' THEN 'EOL2'
				ELSE NULL
			END
FROM	DataOutMacromediaP01GenDed AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[BenefitPlan] =
			CASE
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('3', '4') 		THEN 'PPO'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'2' 			THEN 'EPP'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('5', '6', '7') THEN 'HMO'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'1' 			THEN 'POS'
				WHEN [ProductBAFFCode] = '2'	AND 	[OptionBAFFCode] = 	'1' 			THEN 'DTL'
				WHEN [ProductBAFFCode] = '3'	AND 	[OptionBAFFCode] = 	'1' 			THEN 'VIS'
				/*
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'1' 			THEN 'EOL1'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'2' 			THEN 'EOL2'
				WHEN [ProductBAFFCode] = '14'	AND 	[OptionBAFFCode] = 	'3' 			THEN 'EOL3'
				*/
				ELSE NULL
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'E'


UPDATE	DO
SET		[CoverageCode] =
			CASE
				WHEN [CampuseeCoverageLevelsID] 	IN 	('12', '1', '47', '51')	THEN '1'
				WHEN [CampuseeCoverageLevelsID] 	= 	'3'						THEN '2'
				WHEN [CampuseeCoverageLevelsID] 	= 	'46'					THEN '3'
				WHEN [CampuseeCoverageLevelsID] 	= 	'25'					THEN '4'
				ELSE NULL
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'E'


UPDATE	DO
SET		[PlanType] =
			CASE
				WHEN [ProductBAFFCode] = '1'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN '15'
				WHEN [ProductBAFFCode] = '2'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN '16'
				WHEN [ProductBAFFCode] = '3'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN '17'
				ELSE [PlanType]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'P'


UPDATE	DO
SET		[BenefitPlan] =
			CASE
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('3', '4')		AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'PPONQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'2' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'EPPNQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('5', '6', '7') AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'HMONQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'POSNQM'
				WHEN [ProductBAFFCode] = '2'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'NQDTL1'
				WHEN [ProductBAFFCode] = '3'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 	THEN 'NQVIS1'
				ELSE [BenefitPlan]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'P'


UPDATE	DO
SET		[CoverageCode] =
			CASE
				WHEN [CampuseeCoverageLevelsID] 	= 	'3'		THEN '2'
				WHEN [CampuseeCoverageLevelsID] 	= 	'46'	THEN '3'
				WHEN [CampuseeCoverageLevelsID] 	= 	'25'	THEN '4'
				WHEN [CampuseeCoverageLevelsID] 	= 	'12'	THEN '5'
				WHEN [CampuseeCoverageLevelsID] 	= 	'47'	THEN '6'
				WHEN [CampuseeCoverageLevelsID] 	= 	'51'	THEN '7'
				ELSE NULL
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'P'


UPDATE	DO
SET		[PlanType] =
			CASE
				WHEN [ProductBAFFCode] = '1'	AND 	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46') 	THEN '10'
				WHEN [ProductBAFFCode] = '1'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN '15'
				WHEN [ProductBAFFCode] = '2'	AND 	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46') 	THEN '11'
				WHEN [ProductBAFFCode] = '2'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN '16'
				WHEN [ProductBAFFCode] = '3'	AND 	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46') 	THEN '14'
				WHEN [ProductBAFFCode] = '3'	AND 	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN '17'
				ELSE [PlanType]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'D'


/*************************************************************************
		If Product id = 1, and Coverage Level id = 1 or 3 or 25 or 46, 
		then set to "10" (Non-Domestic Partner Medical)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'10'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 1, and Coverage Level id = 12 or 47 or 51, 
		then set to "15" (Domestic Partner Medical)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'15'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1, and Option id = 12 or 47 or 51, 
		and Dependent Relation Code = 50 or 68, 
		then set to "10" (Non-Domestic Partner Medicall)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'10'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '1'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 2, and Coverage Levle id = 1 or 3 or 25 or 46, 
		then set to "11" (Non-Domestic Partner Dental)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'11'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '2'
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 2, and Coverage Level id = 12 or 47 or 51, 
		then set to "16" (Domestic Partner Dental)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'16'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '2'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 2, and Option id = 12 or 47 or 51, 
		and Dependent Relation Code = 50 or 68, 
		then set to "11" (Non-Domestic Partner Dental)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'11'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '2'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 3, and Coverage Level id = 1 or 3 or 25 or 46, 
		then set to "14" (Non-Domestic Partner Vision)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'14'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '3'
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 3, and Coverage Level id = 12 or 47 or 51, 
		then set to "17" (Domestic Partner Vision)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'17'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '3'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 3, and Option id = 12 or 47 or 51, 
		and Dependent Relation Code = 50 or 68, 
		then set to "14" (Non-Domestic Partner Dental)
*************************************************************************/
UPDATE	DO
SET		[PlanType] 	=	'11'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '3'
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		BenefitPlan
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] =
			CASE
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('3', '4')		AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46') 	THEN 'PPO'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('3', '4')		AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'PPONQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'2' 			AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46') 	THEN 'EPP'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'2' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'EPPNQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('5', '6', '7') AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')	THEN 'HMO'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] IN ('5', '6') 		AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'HMONQM'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')	THEN 'POS'
				WHEN [ProductBAFFCode] = '1'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'POSNQM'
				WHEN [ProductBAFFCode] = '2'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')	THEN 'DTL'
				WHEN [ProductBAFFCode] = '2'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'NQDTL1'
				WHEN [ProductBAFFCode] = '3'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')	THEN 'VIS'
				WHEN [ProductBAFFCode] = '3'	AND 	[OptionBAFFCode] = 	'1' 			AND	[CampuseeCoverageLevelsID] IN ('12', '47', '51') 		THEN 'NQVIS1'
				ELSE NULL
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'D'


/*************************************************************************
		If Product id = 1 and Product id = 3 or 4 (Cigna OOA, Cigna PPO), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "PPO"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'PPO'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('3', '4')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 1 and Option id = 3 or 4 (Cigna OOA, Cigna PPO), 
		and Coverage id = 12 or 47 or 51, then set to "PPONQM" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'PPONQM'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('3', '4')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 3 or 4 (Cigna OOA, Cigna PPO), 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to "PPO" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'PPO'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('3', '4')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 2 (Cigna EPP/HMO), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "EPP"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'EPP'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('2')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 1 and Option id = 2 (Cigna EPP/HMO, 
		and Coverage id = 12 or 47 or 51, then set to "EPPNQM"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'EPPNQM'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('2')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 2 (Cigna EPP/HMO, 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to "EPP"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'EPP'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('2')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 5 (Kaiser HMO), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "HMO" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'HMO'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('5')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 1 and Option id = 5 (Kaiser HMO), 
		and Coverage id = 12 or 47 or 51, then set to "HMONQM" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'HMONQM'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('5')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 5 (Kaiser HMO), 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to	"HMO"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'HMO'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('5')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 1 (BCBS POS Massachusetts), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "POS" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'POS'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')



/*************************************************************************
		If Product id = 1 and Option id = 1 (BCBS POS Massachusetts), 
		and Coverage id = 12 or 47 or 51, then set to "POSNQM" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'POSNQM'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 1 and Option id = 1 (BCBS POS Massachusetts), 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to "POS"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'POS'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '1'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 2 and Option id 1 (Metlife Dental), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "DTL"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'DTL'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '2'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 2 and Option id 1 (Metlife Dental), 
		and Coverage id = 12 or 47 or 51, then set to "NQDTL1" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'NQDTL1'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '2'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 2 and Option id 1 (Metlife Dental), 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to "DTL" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'DTL'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '2'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 3 and Option id = 1 (VSP Vision), 
		and Coverage id = 1 or 3 or 25 or 46, then set to "VIS"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'VIS'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '3'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('1', '3', '25', '46')


/*************************************************************************
		If Product id = 3 and Option id = 1 (VSP Vision), 
		and Coverage id = 12 or 47 or 51, then set to "NQVIS1" 
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'NQVIS1'
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'P'
AND		DO.[ProductBAFFCode] = '3'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		If Product id = 3 and Option id = 1 (VSP Vision), 
		and Coverage id = 12 or 47 or 51 and Dependent Relation Code = 50 or 68, 
		then set to "VIS"
*************************************************************************/
UPDATE	DO
SET		[BenefitPlan] 	=	'VIS'
FROM	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	=	DO.[mapJobsID]
										AND	D.[MapperID]	=	DO.[MapperID]
										AND	D.[eeDependentRelationID] IN (50, 68)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MapperRecordType] = 'D'
AND		DO.[ProductBAFFCode] = '3'
AND		DO.[OptionBAFFCode] IN ('1')
AND 	DO.[CampuseeCoverageLevelsID] IN ('12', '47', '51')


/*************************************************************************
		CoverageCode
*************************************************************************/
UPDATE	DO
SET		[CoverageCode] =
			CASE
				WHEN [CampuseeCoverageLevelsID] 	= 	'3'		THEN '2'
				WHEN [CampuseeCoverageLevelsID] 	= 	'46'	THEN '3'
				WHEN [CampuseeCoverageLevelsID] 	= 	'25'	THEN '4'
				WHEN [CampuseeCoverageLevelsID] 	= 	'12'	THEN '5'
				WHEN [CampuseeCoverageLevelsID] 	= 	'47'	THEN '6'
				WHEN [CampuseeCoverageLevelsID] 	= 	'51'	THEN '7'
				ELSE NULL
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'D'


UPDATE	DO
SET		[RecordType] = [MapperRecordType]
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'D'
AND		[RecordType] != [MapperRecordType]


/*************************************************************************
		Additional CONVERSION
*************************************************************************/
UPDATE	DO
SET		[CoverageElect] =
			CASE
				WHEN [CoverageEndDate] 	IS 	NOT NULL 		THEN 'T'
				WHEN [OptionBAFFCode] 	IN 	('98', '99')	THEN 'W'
				ELSE [CoverageElect]
			END
FROM	DataOutMacromediaP01FSABen AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[CoverageElection] =
			CASE
				WHEN [CoverageEndDate] 	IS 	NOT NULL 		THEN 'T'
				WHEN [OptionBAFFCode] 	IN 	('98', '99')	THEN 'W'
				WHEN [ProductBAFFCode] = '3' AND [OptionBAFFCode] =	'3'	THEN 'W'
				ELSE [CoverageElection]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'E'


UPDATE	DO
SET		[CoverageElection] =
			CASE
				WHEN [CoverageEndDate] 	IS 	NOT NULL 		THEN 'T'
				WHEN [OptionBAFFCode] 	IN 	('98', '99')	THEN 'W'
				WHEN [ProductBAFFCode] = '3' AND [OptionBAFFCode] =	'3'	THEN 'W'
				ELSE [CoverageElection]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'P'


UPDATE	DO
SET		[CoverageElection] =
			CASE
				WHEN [CoverageEndDate] 	IS 	NOT NULL 	THEN 'T'
				ELSE [CoverageElection]
			END
FROM	DataOutMacromediaP01HealthBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MapperRecordType] = 'D'


UPDATE	DO
SET		[CoverageElection] = 'T'
FROM	DataOutMacromediaP01LifeBen AS DO
WHERE	[mapJobsID] 		= 	@intJobsID
AND		[CoverageEndDate] 	IS 	NOT NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01DepBen', 	'NationalID'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01DepBen', 		'DateOfBirth',			106

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01FSABen', 		'EffectiveDate',		106

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01GenDed', 		'EffectiveDate',		106
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01GenDed', 		'DeductionEndDate',		106

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01HealthBen', 	'EffectiveDate',		106
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01HealthBen', 	'CoverageElectionDate',	106

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01LifeBen', 	'EffectiveDate',		106


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01DepBen', 	
								'DateOfBirth',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01FSABen', 	
								'EffectiveDate',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01GenDed', 	
								'EffectiveDate',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01GenDed', 	
								'DeductionEndDate',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01HealthBen', 	
								'EffectiveDate',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01HealthBen', 	
								'CoverageElectionDate',
					     		' ',
					     		'-'
					     	
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01LifeBen', 	
								'EffectiveDate',
					     		' ',
					     		'-'
					     	

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''')
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 106


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/

		/**********************************************************************************************	
						Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	

/************************************************************
		Change Detection for Product id 14, 16 or 18:
		1.	If the Employee Opt out from Product id 14, 16 or 18, then send the 
			record of the previous deduction code and set the Effective Date to 
			Coverage Change Date of the Opt-Out option minus one day.
************************************************************/
INSERT	INTO DataOutMacromediaP01GenDed
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeID],
		[DeductionCode],
		[EffectiveDate],
		[DeductionEndDate],
		[DeductionAddAmount],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				ADO.[IsSubscriber],                                                 -- [IsSubscriber]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[EmployeeID],                                                   -- [EmployeeID]
				ADO.[DeductionCode],                                                -- [DeductionCode]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[CoverageChangeDate] AS datetime)), 106),	-- [EffectiveDate]
				ADO.[DeductionEndDate],                                             -- [DeductionEndDate]
				ADO.[DeductionAddAmount],                                           -- [DeductionAddAmount]
				ADO.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				ADO.[CoverageEndDate],                                              -- [CoverageEndDate]
				ADO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				ADO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				ADO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				ADO.[AdditionalInformation],                                        -- [AdditionalInformation]
				ADO.[CampusProductsID],                                             -- [CampusProductsID]
				ADO.[CampusOptionsID],                                              -- [CampusOptionsID]
				ADO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				1,                                                 					-- [ProcessOrder]
				ADO.[IncludeInFile],                                                -- [IncludeInFile]
				ADO.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'TC'                                                            -- [ActionFlag]
		FROM 	DataOutMacromediaP01GenDed AS DO
				INNER JOIN ArchiveDataOutMacromediaP01GenDed AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND ADO.[MapperID] 			= 	DO.[MapperID] 
					AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
					AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
					AND	ADO.[OptionBAFFCode] 	!= 	'99'
		WHERE 	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[ProductBAFFCode]	IN	('14', '16', '18')
		AND		DO.[ActionFlag]			=	'C'
		AND		DO.[OptionBAFFCode] 	= 	'99'
		)


UPDATE	DO
SET		[ErrorFlag]	= 1
FROM 	DataOutMacromediaP01GenDed AS DO
		INNER JOIN ArchiveDataOutMacromediaP01GenDed AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
			AND	ADO.[OptionBAFFCode] 	!= 	'99'
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ProductBAFFCode]	IN	('14', '16', '18')
AND		DO.[ActionFlag]			=	'C'
AND		DO.[OptionBAFFCode] 	= 	'99'


/************************************************************
		Change Detection for Product id 14, 16 or 18:
		2.	For product id 14, if the option id has changed then send two records. 
			The first record has the deduction code equal to previous deduction 
			code, effective date set to the effective date of the new deduction 
			code minus one day. The second record has the deduction code equal to 
			current deduction code, effective date set to Coverage Change Date of 
			the current deduction code.
************************************************************/
INSERT	INTO DataOutMacromediaP01GenDed
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeID],
		[DeductionCode],
		[EffectiveDate],
		[DeductionEndDate],
		[DeductionAddAmount],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				ADO.[IsSubscriber],                                                 -- [IsSubscriber]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[EmployeeID],                                                   -- [EmployeeID]
				ADO.[DeductionCode],                                                -- [DeductionCode]
--				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [EffectiveDate]
--				ADO.[DeductionEndDate],                                             -- [DeductionEndDate]
				NULL,																-- [EffectiveDate]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [DeductionEndDate]
				ADO.[DeductionAddAmount],                                           -- [DeductionAddAmount]
				ADO.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				ADO.[CoverageEndDate],                                              -- [CoverageEndDate]
				ADO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				ADO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				ADO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				ADO.[AdditionalInformation],                                        -- [AdditionalInformation]
				ADO.[CampusProductsID],                                             -- [CampusProductsID]
				ADO.[CampusOptionsID],                                              -- [CampusOptionsID]
				ADO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				1,                                                 					-- [ProcessOrder]
				ADO.[IncludeInFile],                                                -- [IncludeInFile]
				ADO.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'TC'                                                            -- [ActionFlag]
		FROM 	DataOutMacromediaP01GenDed AS DO
				INNER JOIN ArchiveDataOutMacromediaP01GenDed AS ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND ADO.[MapperID] 			= 	DO.[MapperID] 
					AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
					AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
		WHERE 	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[ProductBAFFCode]	=	'14'
		AND		DO.[ActionFlag]			=	'C'
		)


UPDATE	DO
SET		[ProcessOrder]	=	2
FROM 	DataOutMacromediaP01GenDed AS DO
		INNER JOIN ArchiveDataOutMacromediaP01GenDed AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ProductBAFFCode]	=	'14'
AND		DO.[ActionFlag]			=	'C'


/************************************************************
		Change Detection for Product id 14, 16 or 18:
		4.	If the employee changes Product id 22 from Option id 1 
		to Option id 99 Waive, the Waive record should be sent in 
		the file. 
		Effective Date should be set to null, and Deduction End Date 
		should be set to Coverage Change Date of the opt-out option minus one day.
************************************************************/
UPDATE	DO
SET		[EffectiveDate]		=	NULL,
		[DeductionEndDate]	=	CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106)
FROM 	DataOutMacromediaP01GenDed AS DO
		INNER JOIN ArchiveDataOutMacromediaP01GenDed AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ProductBAFFCode]	=	'22'
AND		DO.[ActionFlag]			=	'C'
AND		DO.[OptionBAFFCode]		=	'99'


/************************************************************
		Change Detection for health_benefit file:
		1.	Domestic Partner record and Dependent Record - filed # 8: If the 
			employee changes the coverage level id from 12,47 or 51 to other 
			coverage level id that are not 12,47 or 51, then send two records. 
			The first record is the record of the previous benefit plan, set the 
			effective date to the effective date of the current benefit plan 
			minus one day, set coverage election to "T". The second record is the 
			record of the current benefit plan, and set the effective date to 
			Coverage Change Date of the current benefit plan, set coverage 
			election to "E".
************************************************************/
-- Employee
INSERT	INTO DataOutMacromediaP01HealthBen(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeID],
		[DependentBenefit],
		[PlanType],
		[EffectiveDate],
		[CoverageElection],
		[CoverageElectionDate],
		[BenefitPlan],
		[CoverageCode],
		[MapperRecordType],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				ADO.[IsSubscriber],                                                 -- [IsSubscriber]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[RecordType],                                                   -- [RecordType]
				ADO.[EmployeeID],                                                   -- [EmployeeID]
				ADO.[DependentBenefit],                                             -- [DependentBenefit]
				ADO.[PlanType],                                                     -- [PlanType]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [EffectiveDate]
				'T',                                             					-- [CoverageElection]
				-- ADO.[CoverageElectionDate],                                         -- [CoverageElectionDate]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [CoverageElectionDate]
				ADO.[BenefitPlan],                                                  -- [BenefitPlan]
				ADO.[CoverageCode],                                                 -- [CoverageCode]
				ADO.[MapperRecordType],                                             -- [MapperRecordType]
				ADO.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				ADO.[CoverageEndDate],                                              -- [CoverageEndDate]
				ADO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				ADO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				ADO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				ADO.[AdditionalInformation],                                        -- [AdditionalInformation]
				ADO.[CampusProductsID],                                             -- [CampusProductsID]
				ADO.[CampusOptionsID],                                              -- [CampusOptionsID]
				ADO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				1,                                                 					-- [ProcessOrder]
				ADO.[IncludeInFile],                                                -- [IncludeInFile]
				ADO.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'TC'                                                            -- [ActionFlag]
		FROM 	DataOutMacromediaP01HealthBen AS DO
				INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
					ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
					AND ADO.[MapperID] 				= 	DO.[MapperID] 
					AND ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode] 
					AND ADO.[CoverageLevelBAFFCode] != 	DO.[CoverageLevelBAFFCode] 
					AND	ADO.[CoverageLevelBAFFCode] IN ('12', '47', '51')
		WHERE 	DO.[mapJobsID] 				= 	@intJobsID
		AND		DO.[DependentsMapperID] 	IS 	NULL							-- Employee only
		AND		DO.[ActionFlag]				=	'C'
		AND		DO.[CoverageLevelBAFFCode] 	NOT IN ('12', '47', '51')
		)


-- Dependent
INSERT	INTO DataOutMacromediaP01HealthBen(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeID],
		[DependentBenefit],
		[PlanType],
		[EffectiveDate],
		[CoverageElection],
		[CoverageElectionDate],
		[BenefitPlan],
		[CoverageCode],
		[MapperRecordType],
		[CoverageChangeDate],
		[CoverageEndDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				ADO.[IsSubscriber],                                                 -- [IsSubscriber]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[RecordType],                                                   -- [RecordType]
				ADO.[EmployeeID],                                                   -- [EmployeeID]
				ADO.[DependentBenefit],                                             -- [DependentBenefit]
				ADO.[PlanType],                                                     -- [PlanType]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [EffectiveDate]
				'T',                                             					-- [CoverageElection]
				-- ADO.[CoverageElectionDate],                                         -- [CoverageElectionDate]
				CONVERT(varchar, DATEADD(d, -1, CAST(DO.[EffectiveDate] AS datetime)), 106),	-- [CoverageElectionDate]
				ADO.[BenefitPlan],                                                  -- [BenefitPlan]
				ADO.[CoverageCode],                                                 -- [CoverageCode]
				ADO.[MapperRecordType],                                             -- [MapperRecordType]
				ADO.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				ADO.[CoverageEndDate],                                              -- [CoverageEndDate]
				ADO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				ADO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				ADO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				ADO.[AdditionalInformation],                                        -- [AdditionalInformation]
				ADO.[CampusProductsID],                                             -- [CampusProductsID]
				ADO.[CampusOptionsID],                                              -- [CampusOptionsID]
				ADO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				1,                                                 					-- [ProcessOrder]
				ADO.[IncludeInFile],                                                -- [IncludeInFile]
				ADO.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'TC'                                                            -- [ActionFlag]
		FROM 	DataOutMacromediaP01HealthBen AS DO
				INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
					ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
					AND ADO.[MapperID] 				= 	DO.[MapperID] 
					AND ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode] 
					AND ADO.[CoverageLevelBAFFCode] != 	DO.[CoverageLevelBAFFCode] 
					AND	ADO.[CoverageLevelBAFFCode] IN ('12', '47', '51')
		WHERE 	DO.[mapJobsID] 				= 	@intJobsID
		AND		DO.[DependentsMapperID] 	IS 	NOT NULL						-- Dependent
		AND		DO.[ActionFlag]				=	'C'
		AND		DO.[CoverageLevelBAFFCode] 	NOT IN ('12', '47', '51')
		)


-- 	Order change record after terminated record 
UPDATE	DO
SET		[CoverageElection]	=	'E',
		[ProcessOrder]		=	2
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
			AND ADO.[MapperID] 				= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode] 
			AND ADO.[CoverageLevelBAFFCode] != 	DO.[CoverageLevelBAFFCode] 
			AND	ADO.[CoverageLevelBAFFCode] IN ('12', '47', '51')
WHERE 	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[DependentsMapperID] 	IS 	NULL						-- Employee only
AND		DO.[ActionFlag]				=	'C'
AND		DO.[CoverageLevelBAFFCode] 	NOT IN ('12', '47', '51')


UPDATE	DO
SET		[CoverageElection]	=	'E',
		[ProcessOrder]		=	2
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
			AND ADO.[MapperID] 				= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode] 
			AND ADO.[CoverageLevelBAFFCode] != 	DO.[CoverageLevelBAFFCode] 
			AND	ADO.[CoverageLevelBAFFCode] IN ('12', '47', '51')
WHERE 	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[DependentsMapperID] 	IS 	NOT NULL					-- Dependent only
AND		DO.[ActionFlag]				=	'C'
AND		DO.[CoverageLevelBAFFCode] 	NOT IN ('12', '47', '51')


UPDATE	DO
SET		[ErrorFlag]	= 2
FROM 	DataOutMacromediaP01HealthBen AS DO
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ErrorFlag]			IS	NULL
AND		DO.[ActionFlag]			NOT	LIKE 'T%'
AND		DO.[CoverageEndDate] 	IS 	NOT NULL


/**********************************************************************************************	
		Do not send dependent record
		3 Employee + Spouse 
		12 Employee + Domestic Partner 
		25 Employee + Family 
		46 Employee + Child(ren) 
		47 Employee + Partner's Child(ren) 
		51 Employee + Domestic Partner + Child(ren) 
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag]		=	3
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
			AND ADO.[MapperID] 				= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 		= 	DO.[ProductBAFFCode] 
			AND ADO.[CoverageLevelBAFFCode] != 	DO.[CoverageLevelBAFFCode] 
			AND	ADO.[CoverageLevelBAFFCode] IN ('3', '12', '25', '46', '47', '51')
WHERE 	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[DependentsMapperID] 	IS 	NOT NULL						-- Dependent only
AND		DO.[ActionFlag]				=	'C'
AND		DO.[CoverageLevelBAFFCode] 	=	'1'


/**********************************************************************************************	
		Nuchada Prypriroonrojn <nprypiroonrojn>, 2/3/2005: 
		In general deduction file, CC benefit, we only want to send waive only if 
		employee change from elect to waive. If the employee alreay has waive, or 
		don't have this benefit before then select waive, we don't want to include
		waive in the file. for example, we don't want to send EE Id 1181,1914
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag]		=	4
FROM 	DataOutMacromediaP01GenDed AS DO
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ActionFlag] 		= 	'N'
AND		DO.[ProductBAFFCode]	=	'22'
AND		DO.[OptionBAFFCode]		=	'99'


UPDATE	DO
SET		[ErrorFlag]		=	5
FROM 	DataOutMacromediaP01GenDed AS DO
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ActionFlag] 		= 	'C'
AND		DO.[ProductBAFFCode]	=	'22'
AND		DO.[OptionBAFFCode]		!=	'99'


/**********************************************************************************************	
		Do not send dependent record if changed to Opt Out
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag]		=	6
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	!= 	DO.[OptionBAFFCode] 
WHERE 	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[DependentsMapperID] 	IS 	NOT NULL						-- 	Dependent only
AND		DO.[ActionFlag]				=	'C'
AND		(
			(DO.[OptionBAFFCode]		IN	('98', '99')) OR			--	Non Vision
			(
				DO.[ProductBAFFCode]	= 	'3'		AND					--	Vision
				DO.[OptionBAFFCode]		= 	'3'
			)
		)
		

/**********************************************************************************************	
		health_benefit.csv
		Employee Record
		If Product id = 1,2, or 3 and Option id = 99 (Waive), then set Benefit Plan = Benefit Plan prior to Waive.
**********************************************************************************************/
UPDATE	DO
SET		[BenefitPlan]	=	ADO.[BenefitPlan]
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND	ADO.[MapperRecordType]	=	DO.[MapperRecordType]
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	NOT	IN	('98', '99')
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[MapperRecordType] 	= 	'E'
AND		DO.[ProductBAFFCode]	IN	('1', '2')
AND		DO.[OptionBAFFCode]		IN	('98', '99')


UPDATE	DO
SET		[BenefitPlan]	=	ADO.[BenefitPlan]
FROM 	DataOutMacromediaP01HealthBen AS DO
		INNER JOIN ArchiveDataOutMacromediaP01HealthBen AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND ADO.[MapperID] 			= 	DO.[MapperID] 
			AND	ADO.[MapperRecordType]	=	DO.[MapperRecordType]
			AND ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode] 
			AND ADO.[OptionBAFFCode] 	NOT	IN	('98', '3')
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[MapperRecordType] 	= 	'E'
AND		DO.[ProductBAFFCode]	=	'3'
AND		DO.[OptionBAFFCode]		IN	('98', '3')


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END
	

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
--Purge the data for the load
DELETE
FROM	DataOutMacromediaP01Log
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutMacromediaP01Log --
************************************************************/
INSERT	INTO DataOutMacromediaP01Log(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SystemDate],
		[Field2],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				NULL,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				GETDATE(),                                                   -- [SystemDate]
				'COMPLETED',                                                       -- [Field2]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaP01Log', 	'SystemDate',	106


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersId, 
								@intJobsId, 
								'DataOutMacromediaP01Log', 	
								'SystemDate',
					     		' ',
					     		'-'
					     	

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


/*************************************************************************
		sp_br_Surround_Fields_With_Double_Quotes
*************************************************************************/
DECLARE	@ret_code	int

EXEC @ret_code = [dbo].[sp_br_Surround_Fields_With_Double_Quotes]	@intJobsID


/*************************************************************************
		remove extra quote for DependentName
*************************************************************************/
UPDATE	DO
SET		[DependentName] = SUBSTRING([DependentName], 2, LEN([DependentName]) - 2)
FROM	DataOutMacromediaP01DepBen AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEFT([DependentName], 1) = '"'
AND		RIGHT([DependentName], 1) = '"'


IF @ret_code != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	[mapFileLoadLogID] = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
			WHEN 13 THEN 'Error There was a Problem with sp_br_Surround_Fields_With_Double_Quotes.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
