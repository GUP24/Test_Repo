create procedure stage.sp_DATAOUT_Northside_C11_SBS_COBRA
	(	
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int
	)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideC11COBRASubscriber table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		11/04/2002
			Hung Bui	Modified	02/17/2003
			Hung Bui	Modified	02/27/2003
									We're no longer use values like ProductName, OptionName, ...
									Instead, we will use BAFF code and do a custom conversion.
			Hung Bui	Modified	03/10/2003
									More changes according to version 1.4
			Hung Bui	Modified	03/17/2003
									More changes according to version 1.7
			Thuy Bui	06/27/2005	Version 2005.02
									Use coverage end date from the cobra table instead of the coverage table
			Thuy Bui	07/11/2005	Modified code to pull dead employees
			
			R.Collins	07/18/2005	Added DESC qualifier to ORDER BY Clause in Dynamic SQL retrieving history.
			
			R.Collins	08/17/2005	Per QB #326 and ISD 2005.05 updated logic for EventDate field #14 for Participant and Dependent records
			
			Thuy Bui	09/19/2005	TD #95
									Nuchada Prypriroonrojn <nprypiroonrojn>, 9/19/2005:  
									for event id 9 and 11, If there are no coverage end date for the employee coverage, 
									then do not populate the employee record with coverage end date.
									
			R. Collins	03/03/2006	TD #1129 (BAEDI) 
									Loss of Dependent Coverage event is not populating the Employee record with Med, Dent and Vision fields:
									Plan, Coverage level and volume.  
									
			R. Collins	05/10/2006	TD #1324 (BAEDI) & ITG #38250
									Bug fix to address COBRA Records not being properly marked in CAMPUS.  Dependent Record update to TableRecordID
									was missing a join.

			Thuy Bui	07/19/2006	TD #1491, NISD- C11 passing incorrect QLE date for dependent	
			
			Gopala		01/24/2007	TD #2040
									Product 1 - Exclude Option 15.
									
			Bobby Viall	05/23/2007	TD #2321
									Added Product 72 - Retiree Medical
									
			Bobby Viall	07/23/2008	TD #3062
									Added Person INSERT statement to account for events 9 & 11
									
			Gopala		09/17/2008	Removed EmployersID from JOINs due to slow performance.
			
			Anthony		11/14/2008	TD #3062	
									Added join to DependentsID in PersonDependentCobraCoverage45 in Dependents Termed Section

			Gopala		01/27/2009	TD #3380
									Do Not send Prod 1 Opt 28
									
			R. Collins	06/09/2009	TD #3498
									Added support for eeEventsID = 98
												
			R. Collins	07/31/2009	TD #3498 - Revision #2
									Added support for Plan / Coverage level for events 11, 98
									
			R. Collins	09/10/2010	QC #100574 
									Removed EXECUCTION for PersonHistory inserts in certain situations which fail 
									due to older Linked-Server logic still being present.
									

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 253
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutNorthsideC11COBRASubscriber Table
DELETE
FROM	DataOutNorthsideC11COBRASubscriber
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


DELETE
FROM	DataOutNorthsideC11COBRADependent
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRASubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[RecordType],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[HireDate],
		[EventDate],
		[EventName],
		[CreditableCoverage],
		[MedicalPlan],
		[MedicalCoverageLevel],
		[MedicalProductStartDate],
		[MedicalCoverageEndDate],
		[MedicalMonthlyPremium],
		[DentalPlan],
		[DentalCoverageLevel],
		[DentalProductStartDate],
		[DentalCoverageEndDate],
		[DentalMonthlyPremium],
		[VisionPlan],
		[VisionCoverageLevel],
		[VisionProductStartDate],
		[VisionCoverageEndDate],
		[VisionMonthlyPremium],
		[HealthCareFSA],
		[PayPeriodCost],
		[NbOfPayChecks],
		[OrgField2ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
																				-- [TableRecordIDMedical],
																				-- [TableRecordIDDental],
																				-- [TableRecordIDVision],
																				-- [TableRecordIDFSA],
				'Q',                                                 			-- [RecordType]
				P.[SSN],                                                        -- [SSN]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				P.[eeGenderID],                                                 -- [eeGenderID]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
				NULL,	                        								-- [EventDate]
				CASE
     				WHEN PDCC.[eeEventsID] = 67 THEN 'Class Change (C)'
     				ELSE EVNT.[EventName]                                             
    			END,                                               -- [EventName]
				-- Stat.[Description],                                             -- [EventName]
				Null,															-- [CreditableCoverage]
				Null,															-- [MedicalPlan]
				Null,															-- [MedicalCoverageLevel]
				Null,															-- [MedicalProductStartDate]
				Null,															-- [MedicalCoverageEndDate]
				Null,															-- [MedicalMonthlyPremium]
				Null,															-- [DentalPlan]
				'Not Covered',													-- [DentalCoverageLevel]
				Null,															-- [DentalProductStartDate]
				Null,															-- [DentalCoverageEndDate]
				Null,															-- [DentalMonthlyPremium]
				Null,															-- [VisionPlan]
				Null,															-- [VisionCoverageLevel]
				Null,															-- [VisionProductStartDate]
				Null,															-- [VisionCoverageEndDate]
				Null,															-- [VisionMonthlyPremium]
				Null,															-- [HealthCareFSA]
				Null,															-- [PayPeriodCost]
				Null,															-- [NbOfPayChecks]
				Null,															-- [OrgField2ID]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL			
																ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
																AND	CEL.[LocationFlag] 			= 	0
				INNER JOIN PersonDependentCobraCoverage45 PDCC	ON 	PDCC.mapJobsID 				= 	P.mapJobsID
																
																AND	PDCC.PersonsID 				= 	P.PersonsID
																AND	PDCC.DependentsID 			IS 	NULL
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.mapJobsID 				= 	PDCC.mapJobsID
																
																AND PC.PersonsID 				= 	PDCC.PersonsID
																AND	PC.ProductsID				= 	PDCC.ProductsID
																AND PC.OptionsID 				= 	PDCC.OptionsID
																AND	PC.CoverageBeginDate 		!= 	PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PDCC.ProductsID
																AND	(CAST(PROD.EmployerKey AS int) IN (1, 2, 3, 19, 72))	-- 1	==	Medical
																															-- 2	==	Dental
																															-- 3	==	Vision
																															-- 19	== 	HC FSA
																															-- 72	==	Retiree Medical
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PDCC.eeEventsID
		WHERE 	P.mapJobsID = @intJobsID
		-- TD #1387
		--AND 	DateAdd(d, 30, getdate()) <= PDCC.[CoverageEndDate]
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data  - added for TD #3062
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRASubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[RecordType],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[HireDate],
		[EventDate],
		[EventName],
		[CreditableCoverage],
		[MedicalPlan],
		[MedicalCoverageLevel],
		[MedicalProductStartDate],
		[MedicalCoverageEndDate],
		[MedicalMonthlyPremium],
		[DentalPlan],
		[DentalCoverageLevel],
		[DentalProductStartDate],
		[DentalCoverageEndDate],
		[DentalMonthlyPremium],
		[VisionPlan],
		[VisionCoverageLevel],
		[VisionProductStartDate],
		[VisionCoverageEndDate],
		[VisionMonthlyPremium],
		[HealthCareFSA],
		[PayPeriodCost],
		[NbOfPayChecks],
		[OrgField2ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
																				-- [TableRecordIDMedical],
																				-- [TableRecordIDDental],
																				-- [TableRecordIDVision],
																				-- [TableRecordIDFSA],
				'Q',                                                 			-- [RecordType]
				P.[SSN],                                                        -- [SSN]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				P.[eeGenderID],                                                 -- [eeGenderID]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
				NULL,	                        								-- [EventDate]
				CASE
     				WHEN PDCC.[eeEventsID] = 67 THEN 'Class Change (C)'
     				ELSE EVNT.[EventName]                                             
    			END,                                               -- [EventName]
				-- Stat.[Description],                                             -- [EventName]
				Null,															-- [CreditableCoverage]
				Null,															-- [MedicalPlan]
				Null,															-- [MedicalCoverageLevel]
				Null,															-- [MedicalProductStartDate]
				Null,															-- [MedicalCoverageEndDate]
				Null,															-- [MedicalMonthlyPremium]
				Null,															-- [DentalPlan]
				'Not Covered',													-- [DentalCoverageLevel]
				Null,															-- [DentalProductStartDate]
				Null,															-- [DentalCoverageEndDate]
				Null,															-- [DentalMonthlyPremium]
				Null,															-- [VisionPlan]
				Null,															-- [VisionCoverageLevel]
				Null,															-- [VisionProductStartDate]
				Null,															-- [VisionCoverageEndDate]
				Null,															-- [VisionMonthlyPremium]
				Null,															-- [HealthCareFSA]
				Null,															-- [PayPeriodCost]
				Null,															-- [NbOfPayChecks]
				Null,															-- [OrgField2ID]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL			
																ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
																AND	CEL.[LocationFlag] 			= 	0
				INNER JOIN PersonDependentCobraCoverage45 PDCC	ON 	PDCC.mapJobsID 				= 	P.mapJobsID
																
																AND	PDCC.PersonsID 				= 	P.PersonsID
																AND	PDCC.DependentsID 			IS NOT NULL
																-- TD #3498 (added support for event 98)
																AND PDCC.eeEventsID				IN (9, 11, 98)
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.mapJobsID 				= 	PDCC.mapJobsID
																
																AND PC.PersonsID 				= 	PDCC.PersonsID
																AND	PC.ProductsID				= 	PDCC.ProductsID
																AND PC.OptionsID 				= 	PDCC.OptionsID
																AND	PC.CoverageBeginDate 		!= 	PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PDCC.ProductsID
																AND	(CAST(PROD.EmployerKey AS int) IN (1, 2, 3, 19, 72))	-- 1	==	Medical
																															-- 2	==	Dental
																															-- 3	==	Vision
																															-- 19	== 	HC FSA
																															-- 72	==	Retiree Medical
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PDCC.eeEventsID
		WHERE 	P.mapJobsID = @intJobsID
		-- TD #1387
		--AND 	DateAdd(d, 30, getdate()) <= PDCC.[CoverageEndDate]
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Medical Data 
************************************************************/
UPDATE	DO
SET		[MedicalPlan] 				= 	OPT.[EmployerKey],
		[MedicalCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[MedicalProductStartDate] 	= 	PC.[ProductStartDate],
		[MedicalCoverageEndDate] 	= 	PC.[CoverageEndDate],
		[MedicalMonthlyPremium] 	= 	PC.[MonthlyPremium],
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID 			= 	@intJobsID
AND		CEL.[LocationFlag] 		= 	0
AND		PDCC.DependentsID 		IS 	NULL
AND		PC.CoverageBeginDate 	!= 	PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))								-- 1	==	Medical
																				-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Dental Data 
************************************************************/
UPDATE	DO
SET		[DentalPlan] 				= 	OPT.[EmployerKey],
		[DentalCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[DentalProductStartDate] 	= 	PC.[ProductStartDate],
		[DentalCoverageEndDate] 	= 	PC.[CoverageEndDate],
		[DentalMonthlyPremium] 		= 	PC.[MonthlyPremium],
		[TableRecordIDDental] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 2)										-- 2	==	Dental


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Vision Data 
************************************************************/
UPDATE	DO
SET		[VisionPlan] 				= 	OPT.[EmployerKey],
		[VisionCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[VisionProductStartDate] 	= 	PC.[ProductStartDate],
		[VisionCoverageEndDate] 	= 	PC.[CoverageEndDate],
		[VisionMonthlyPremium] 		= 	PC.[MonthlyPremium],
		[TableRecordIDVision] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 3)										-- 3	==	Vision


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON HCFSA Data 
************************************************************/
UPDATE	DO
SET		[HealthCareFSA] = 
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN 'SBS'
				ELSE Null
			END,
		[PayPeriodCost] = 
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) AS varchar)
			END,
		[NbOfPayChecks]	= CAST(Pay.[NbOfPayChecks] AS varchar),                 -- [NbOfPayChecks]
		[OrgField2ID] = OFV.[EmployerKey],                                       -- [OrgField2ID]
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID]			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PC.eeEventID
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
		INNER JOIN camPayCycle AS Pay					ON 	Pay.[PayCycleID] 			= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue45 AS POV				
														ON	POV.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OFV			
														ON	OFV.[OrgFieldID] 			= 	POV.[OrgField2ID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 19)									-- 19	==	HCFSA


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[RecordType],
		[EmployeeSSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[SSN],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[EventDate],
		[EventName],
		[RelationShipName],
		[MedicalProductStartDate],
		[MedicalCoverageEndDate],
		[DentalProductStartDate],
		[DentalCoverageEndDate],
		[VisionProductStartDate],
		[VisionCoverageEndDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				D.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				D.[DependentsID],                                               -- [DependentsID]
																				-- [TableRecordIDMedical],
																				-- [TableRecordIDDental],
																				-- [TableRecordIDVision],
																				-- [TableRecordIDFSA],
				'Q',                                                   			-- [RecordType]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                                 -- [MiddleName]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				D.[eeGenderID],                                                 -- [eeGenderID]
				D.[SSN],                                                        -- [SSN]
				D.[Address],                                                    -- [Address]
				D.[Address2],                                                   -- [Address2]
				D.[City],                                                       -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				NULL,	                        								-- [EventDate]
				CASE
     				WHEN PDCC.[eeEventsID] = 67 THEN 'Class Change (C)'
     				ELSE EVNT.[EventName]                                             
    			END,                                               -- [EventName]
				-- Stat.[Description],                                          -- [EventName]
				CAST(D.[eeDependentRelationID] AS varchar),                     -- [RelationShipName]
				Null,															-- [MedicalProductStartDate]
				Null,															-- [MedicalCoverageEndDate]
				Null,															-- [DentalProductStartDate]
				Null,															-- [DentalCoverageEndDate]
				Null,															-- [VisionProductStartDate]
				Null,															-- [VisionCoverageEndDate]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			
																ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
				INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																AND	D.PersonsID 				= 	P.PersonsID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																
																AND	PDCC.PersonsID 				= 	P.PersonsID
																AND PDCC.DependentsID			IS	NOT NULL
																AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																
																AND PC.PersonsID 				= 	PDCC.PersonsID
																AND	PC.ProductsID 				= 	PDCC.ProductsID
																AND PC.OptionsID 				= 	PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																AND	DC.DependentsID 			= 	D.DependentsID
																AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PDCC.ProductsID
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PDCC.eeEventsID
		WHERE 	P.mapJobsID = @intJobsID
		AND		CEL.[LocationFlag] = 0
		AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 2, 3, 19, 72))		-- 1	==	Medical
																			-- 2	==	Dental
																			-- 3	==	Vision
																			-- 19	== 	HC FSA
																			-- 72	==	Retiree Medical
		-- TD #1387
		--AND 	DateAdd(d, 30, getdate()) >= PDCC.[CoverageEndDate]
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Medical Data 
************************************************************/
UPDATE	DO
SET		[MedicalProductStartDate] 	= 	PC.[ProductStartDate],
		[MedicalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			IS	NOT NULL
														AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))								-- 1	==	Medical
																				-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Dental Data 
************************************************************/
UPDATE	DO
SET		[DentalProductStartDate] 	= 	PC.[ProductStartDate],
		[DentalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDDental] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			IS	NOT NULL
														AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 2)								-- 2	==	Dental


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Vision Data 
************************************************************/
UPDATE	DO
SET		[VisionProductStartDate] 	= 	PC.[ProductStartDate],
		[VisionCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDVision] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			IS	NOT NULL
														AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 3)								-- 3	==	Vision


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for termed
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[RecordType],
		[EmployeeSSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[SSN],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[EventDate],
		[EventName],
		[RelationShipName],
		[MedicalProductStartDate],
		[MedicalCoverageEndDate],
		[DentalProductStartDate],
		[DentalCoverageEndDate],
		[VisionProductStartDate],
		[VisionCoverageEndDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				D.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				D.[DependentsID],                                               -- [DependentsID]
																				-- [TableRecordIDMedical],
																				-- [TableRecordIDDental],
																				-- [TableRecordIDVision],
																				-- [TableRecordIDFSA],
				'Q',                                                   			-- [RecordType]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                                 -- [MiddleName]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				D.[eeGenderID],                                                 -- [eeGenderID]
				D.[SSN],                                                        -- [SSN]
				D.[Address],                                                    -- [Address]
				D.[Address2],                                                   -- [Address2]
				D.[City],                                                       -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				NULL,	                       	 								-- [EventDate]
				CASE
     				WHEN PDCC.[eeEventsID] = 67 THEN 'Class Change (C)'
     				ELSE EVNT.[EventName]                                             
    			END,                                               -- [EventName]
				-- Stat.[Description],                                             -- [EventName]
				CAST(D.[eeDependentRelationID] AS varchar),                     -- [RelationShipName]
				Null,															-- [MedicalProductStartDate]
				Null,															-- [MedicalCoverageEndDate]
				Null,															-- [DentalProductStartDate]
				Null,															-- [DentalCoverageEndDate]
				Null,															-- [VisionProductStartDate]
				Null,															-- [VisionCoverageEndDate]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			
																ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
				INNER JOIN Dependents45 AS D 					ON 	D.mapJobsID 				= 	P.mapJobsID
																AND	D.PersonsID 				= 	P.PersonsID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.mapJobsID 				= 	P.mapJobsID
																AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID  --- TD #3062 - Anthony
																AND	PDCC.PersonsID 				= 	P.PersonsID
																AND	PDCC.eeCoverageLevelsID		>	1
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.mapJobsID 				= 	P.mapJobsID
																
																AND PC.PersonsID 				= 	PDCC.PersonsID
																AND	PC.ProductsID 				= 	PDCC.ProductsID
																AND PC.OptionsID 				= 	PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 			ON 	DC.mapJobsID 				= 	D.mapJobsID
																AND	DC.DependentsID 			= 	D.DependentsID
																AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
																-- AND	PDCC.eeEventsID 			= 	DC.eeEventID							--CCR Added More Join to force strict on same event
																-- AND	PDCC.EventDate 				= 	DC.EventDate
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PDCC.ProductsID
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PDCC.eeEventsID
		WHERE 	P.mapJobsID = @intJobsID
		AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 3)					-- 1	==	Medical
																				-- 2	==	Dental
																				-- 3	==	Vision
		AND		(
						P.TerminationDate 	IS NOT NULL
					OR	PDCC.[eeEventsID]	=	41
				)	
		AND		D.DependentsID NOT IN
				(
					SELECT	D.DependentsID
					FROM	DataOutNorthsideC11COBRADependent AS DO
							INNER JOIN Dependents45 AS D	ON 	D.mapJobsID 	= 	DO.mapJobsID
															AND	D.MapperID 		= 	DO.DependentsMapperID
					WHERE	D.mapJobsID = @intJobsID
					AND		D.DependentsID IS NOT NULL
				)
		-- TD #1387
		--AND 	DateAdd(d, 30, getdate()) >= PDCC.[CoverageEndDate]		
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
		 Update DEPENDENT Medical Data 
************************************************************/
UPDATE	DO
SET		[MedicalProductStartDate] 	= 	PC.[ProductStartDate],
		[MedicalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
														AND	D.DependentsID				=	DO.[DependentsID] -- TD #1324
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID 			= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(
				P.TerminationDate 	IS NOT NULL
			OR	PDCC.[eeEventsID]	=	41
		)	
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))							-- 1	==	Medical
																			-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Dental Data 
************************************************************/
UPDATE	DO
SET		[DentalProductStartDate] 	= 	PC.[ProductStartDate],
		[DentalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDDental] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
														AND	D.DependentsID				=	DO.[DependentsID] -- TD #1324														
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID 			= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(
				P.TerminationDate 	IS NOT NULL
			OR	PDCC.[eeEventsID]	=	41
		)	
AND		(CAST(PROD.EmployerKey AS int) = 2)								-- 2	==	Dental


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Vision Data 
************************************************************/
UPDATE	DO
SET		[VisionProductStartDate] 	= 	PC.[ProductStartDate],
		[VisionCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDVision] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
														AND	D.DependentsID				=	DO.[DependentsID] -- TD #1324
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID 			= 	D.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(
				P.TerminationDate 	IS NOT NULL
			OR	PDCC.[eeEventsID]	=	41
		)	
AND		(CAST(PROD.EmployerKey AS int) = 3)								-- 3	==	Vision


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert data into DataOutNorthsideC11COBRASubscriber
		for dependent w/o subscriber
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRASubscriber
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[TableRecordIDMedical],
		[TableRecordIDDental],
		[TableRecordIDVision],
		[TableRecordIDFSA],
		[RecordType],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[HireDate],
		[EventDate],
		[EventName],
		[CreditableCoverage],
		[MedicalPlan],
		[MedicalCoverageLevel],
		[MedicalProductStartDate],
		[MedicalCoverageEndDate],
		[MedicalMonthlyPremium],
		[DentalPlan],
		[DentalCoverageLevel],
		[DentalProductStartDate],
		[DentalCoverageEndDate],
		[DentalMonthlyPremium],
		[VisionPlan],
		[VisionCoverageLevel],
		[VisionProductStartDate],
		[VisionCoverageEndDate],
		[VisionMonthlyPremium],
		[HealthCareFSA],
		[PayPeriodCost],
		[NbOfPayChecks],
		[OrgField2ID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				D.[mapEmployersID],                                               -- [mapEmployersID]
				D.[mapJobsID],                                                    -- [mapJobsID]
				D.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				D.[PersonsID],                                                    -- [PersonsID]
				D.[PersonsMapperID],                                              -- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				D.[PersonsMapperID],                                              -- [MapperID]
				NULL,                                         -- [TableRecordIDMedical]
				NULL,                                          -- [TableRecordIDDental]
				NULL,                                          -- [TableRecordIDVision]
				NULL,                                             -- [TableRecordIDFSA]
				'Q',                                                   			-- [RecordType]
				P.[SSN],                                                  		-- [SSN]
				P.[LastName],                                                     -- [LastName]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				P.[DateOfBirth],                                                  -- [DateOfBirth]
				P.[eeGenderID],                                                   -- [eeGenderID]
				P.[Address],                                                      -- [Address]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HireDate],                                                     -- [HireDate]
				--D.[EventDate],                                                    -- [EventDate]
				NULL,																-- [EventDate]
				D.[EventName],                                                    -- [EventName]
				NULL,                                           -- [CreditableCoverage]
				NULL,                                                  -- [MedicalPlan]
				NULL,                                         -- [MedicalCoverageLevel]
				D.[MedicalProductStartDate],                                      -- [MedicalProductStartDate]
				-- D.[MedicalCoverageEndDate],                                       -- [MedicalCoverageEndDate]
				(
					SELECT	DISTINCT
							PC.[CoverageEndDate]
					FROM	PersonCoverage45 AS PC
							INNER JOIN camProducts AS PROD	
															ON	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	=	'1'
					WHERE	PC.[mapJobsID] = @intJobsID
					AND		PC.[PersonsID] = D.[PersonsID]
				),																	-- [MedicalCoverageEndDate]
				NULL,                                        -- [MedicalMonthlyPremium]
				NULL,                                                   -- [DentalPlan]
				NULL,                                          -- [DentalCoverageLevel]
				D.[DentalProductStartDate],                                       -- [DentalProductStartDate]
				-- D.[DentalCoverageEndDate],                                        -- [DentalCoverageEndDate]
				(
					SELECT	DISTINCT
							PC.[CoverageEndDate]
					FROM	PersonCoverage45 AS PC
							INNER JOIN camProducts AS PROD	
															ON	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	=	'2'
					WHERE	PC.[mapJobsID] = @intJobsID
					AND		PC.[PersonsID] = D.[PersonsID]
				),																	-- [DentalCoverageEndDate]
				NULL,                                         -- [DentalMonthlyPremium]
				NULL,                                                   -- [VisionPlan]
				NULL,                                          -- [VisionCoverageLevel]
				D.[VisionProductStartDate],                                       -- [VisionProductStartDate]
				-- D.[VisionCoverageEndDate],                                        -- [VisionCoverageEndDate]
				(
					SELECT	DISTINCT
							PC.[CoverageEndDate]
					FROM	PersonCoverage45 AS PC
							INNER JOIN camProducts AS PROD	
															ON	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	=	'3'
					WHERE	PC.[mapJobsID] = @intJobsID
					AND		PC.[PersonsID] = D.[PersonsID]
				),																	-- [VisionCoverageEndDate]
				NULL,                                         -- [VisionMonthlyPremium]
				NULL,                                                -- [HealthCareFSA]
				NULL,                                                -- [PayPeriodCost]
				NULL,                                                -- [NbOfPayChecks]
				NULL,                                                  -- [OrgField2ID]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	[DataOutNorthsideC11COBRADependent] AS D
				INNER JOIN Persons45 AS P 							ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[PersonsID]	=	D.[PersonsID]
				LEFT JOIN DataOutNorthsideC11COBRASubscriber AS S 	ON	S.[mapJobsID]	=	D.[mapJobsID]
																	AND	S.[PersonsID]	=	D.[PersonsID]
																	AND	ISNULL(S.[ErrorFlag], 0) = 0
		WHERE 	D.[mapJobsID] = @intJobsID
		AND		ISNULL(D.[ErrorFlag], 0) = 0
		AND		D.[EventName] IN (
									'Loss of Eligible Dependent (C)', '9',
									'Divorce / Annulment (C)', '11',
									'Class Change (C)', '22',
									'Status to Termination', '36',
									'Status to Death', '37',
									'Status to Retirement', '41',
									'Status to LOA without Benefits', '42',
									'Status to Terminated with 4 months of extended benefits', '43',
									'Status to Terminated-COBRA', '44',
									'Status to Retirement with Pay', '47',
									'Status to Terminated with 3 months of extended benefits', '49',
									'Status to Terminated with 2 months of extended benefits', '50',
									'Status to Termination with extended Benefits', '51',
									'Employee Eligible For Medicare  (C) ', '58'
								)
		AND		S.[PersonsID] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 16
		GOTO 	ERRORHANDLER
	END


create table #tmp
      (
      	PersonsID			int,
      	ProducctBAFFCode	varchar(30),
      	eeCoverageLevelsID	int
      	)
      
      
-- Medical
INSERT	INTO #tmp
		(
			PersonsID,
			ProducctBAFFCode,
			eeCoverageLevelsID
		)
		(
			SELECT	DISTINCT
					PDCC.[PersonsID],
					'1',
					PDCC.[eeCoverageLevelsID]
			FROM 	DataOutNorthsideC11COBRASubscriber AS DO
					INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
																		AND	PDCC.[PersonsID]	=	DO.[PersonsID]
																		AND	PDCC.[DependentsID]	IS	NOT NULL
					INNER JOIN camProducts AS PROD						
																		ON	PROD.ProductsID 	= 	PDCC.ProductsID
																		AND	PROD.EmployerKey 	IN	('1','72')
			WHERE 	DO.mapJobsID = @intJobsID
			AND		DO.[MedicalCoverageEndDate] IS NOT NULL
			AND		DO.[MedicalPlan] IS NULL
		)


-- Dental
INSERT	INTO #tmp
		(
			PersonsID,
			ProducctBAFFCode,
			eeCoverageLevelsID
		)
		(
			SELECT	DISTINCT
					PDCC.[PersonsID],
					'2',
					PDCC.[eeCoverageLevelsID]
			FROM 	DataOutNorthsideC11COBRASubscriber AS DO
					INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
																		AND	PDCC.[PersonsID]	=	DO.[PersonsID]
																		AND	PDCC.[DependentsID]	IS	NOT NULL
					INNER JOIN camProducts AS PROD						
																		ON	PROD.ProductsID 	= 	PDCC.ProductsID
																		AND	PROD.EmployerKey 	=	'2'
			WHERE 	DO.mapJobsID = @intJobsID
			AND		DO.[DentalCoverageEndDate] IS NOT NULL
			AND		DO.[DentalPlan] IS NULL
		)


-- Vision
INSERT	INTO #tmp
		(
			PersonsID,
			ProducctBAFFCode,
			eeCoverageLevelsID
		)
		(
			SELECT	DISTINCT
					PDCC.[PersonsID],
					'3',
					PDCC.[eeCoverageLevelsID]
			FROM 	DataOutNorthsideC11COBRASubscriber AS DO
					INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
																		AND	PDCC.[PersonsID]	=	DO.[PersonsID]
																		AND	PDCC.[DependentsID]	IS	NOT NULL
					INNER JOIN camProducts AS PROD						
																		ON	PROD.ProductsID 	= 	PDCC.ProductsID
																		AND	PROD.EmployerKey 	=	'3'
			WHERE 	DO.mapJobsID = @intJobsID
			AND		DO.[VisionCoverageEndDate] IS NOT NULL
			AND		DO.[VisionPlan] IS NULL
		)


DECLARE @iCount	int


SET	@iCount = (
				SELECT	COUNT(*)
				FROM	#tmp
				)

	
IF @iCount > 0
	BEGIN
		DECLARE @varLSPrefix			varchar(500)

		/*************************************************************************
		LINKED SERVER
		Get the Linked Server Info and Link the Server
		Get the Prefix to append to the TableName in the rest of this sp
		*************************************************************************/
		exec sp_Util_AddLinkedServer_WithReturn 	@intEmployersID,
													@intJobsID,
													@varLSPrefix OUTPUT

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 20
				GOTO 	ERRORHANDLER
			END


		DECLARE
				@iPersonsID				int,
				@vcProductBAFFCode		varchar(30),
				@ieeCoverageLevelsID	int,
				@vcSQL					varchar(8000)


			
		create table #PersonCoverageHistory
				(
					PersonsCoverageID			int,
					PersonsID        			int,
					ProductsID       			int,
					OptionsID        			int,
					EmployersID         		int,
					eeCoverageLevelsID  		int,
					CoverageBeginDate   		smalldatetime,
					CoverageChangeDate  		smalldatetime,
					CoverageEndDate     		smalldatetime,
					TerminationAssignmentDate	smalldatetime,
					ProductStartDate            smalldatetime,
					CarrierStartDate            smalldatetime,
					CarrierTerminationDate      smalldatetime,
					ProdOptCovTerminationDate   smalldatetime,
					CoverageCostChangeDate      smalldatetime,
					PseudoSSN                   varchar(15)  ,   
					eeElectionTypeID            int          ,
					eeEventID                   int          ,
					EventDate                   smalldatetime,
					PCPName1                    varchar(100) ,    
					PCPName2                    varchar (100),     
					EstPCP1Patient              tinyint      ,
					EstPCP2Patient              tinyint      ,
					AssignmentDate              smalldatetime,
					PayPeriodCostPre            decimal(18, 2),
					PayPeriodCostPost           decimal(18, 2),
					GoalAmount                  decimal(18, 2),
					MonthlyCostPre              decimal(18, 2),
					MonthlyCostPost             decimal(18, 2),
					MonthlyPremium              decimal(18, 2),
					Volume                      decimal(18, 2),
					EmployerKey                 varchar(30),
					Rate                        decimal(18, 4),
					RatePer                     decimal(18, 2),
					TaxFlag                     tinyint      ,
					BillingCode                 varchar(50),
					ReasonID                    int          ,
					ReasonText                  varchar(256),
					PriorCoverageMonth          int          ,
					DataChangeDate              smalldatetime,
					AuditLogonID                int          ,
					Credits                     decimal      ,
					OriginalVolume              decimal      ,
					VolumeAge                   int          ,
					PaidThroughDate             smalldatetime,
					ChangeComment               varchar(250),
					UpdateNumber                money        ,
					HistoryDataChangeDate       smalldatetime
				)


		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 21
				GOTO 	ERRORHANDLER
			END


		DECLARE Csr CURSOR FOR
		
		SELECT	PersonsID,
				ProducctBAFFCode,
				eeCoverageLevelsID
		FROM    #tmp


		SET NOCOUNT ON
		
		OPEN Csr
		
		FETCH NEXT FROM Csr INTO @iPersonsID, @vcProductBAFFCode, @ieeCoverageLevelsID
		
		WHILE (@@fetch_status <> -1)
		BEGIN

			IF (@@FETCH_STATUS <> -2)

			BEGIN
				SET @vcSQL =
					'
					SELECT 	
							TOP 1
							PC.PersonsCoverageID			,
							PC.PersonsID        			,
							PC.ProductsID       			,
							PC.OptionsID        			,
							PC.EmployersID         			,
							PC.eeCoverageLevelsID  			,
							PC.CoverageBeginDate   			,
							PC.CoverageChangeDate  			,
							PC.CoverageEndDate     		   	,
							PC.TerminationAssignmentDate   	,
							PC.ProductStartDate            	,
							PC.CarrierStartDate            	,
							PC.CarrierTerminationDate      	,
							PC.ProdOptCovTerminationDate   	,
							PC.CoverageCostChangeDate      	,
							PC.PseudoSSN                   	,  
							PC.eeElectionTypeID            	,
							PC.eeEventID                   	,
							PC.EventDate                   	,
							PC.PCPName1                    	,   
							PC.PCPName2                    	,    
							PC.EstPCP1Patient              	,
							PC.EstPCP2Patient              	,
							PC.AssignmentDate              	,
							PC.PayPeriodCostPre            	,
							PC.PayPeriodCostPost           	,
							PC.GoalAmount                  	,
							PC.MonthlyCostPre              	,
							PC.MonthlyCostPost             	,
							PC.MonthlyPremium              	,
							PC.Volume                      	,
							PC.EmployerKey                 	,
							PC.Rate                        	,
							PC.RatePer                     	,
							PC.TaxFlag                     	,
							PC.BillingCode                 	,
							PC.ReasonID                    	,
							PC.ReasonText                  	,
							PC.PriorCoverageMonth          	,
							PC.DataChangeDate              	,
							PC.AuditLogonID                	,
							PC.Credits                     	,
							PC.OriginalVolume              	,
							PC.VolumeAge                   	,
							PC.PaidThroughDate             	,
							PC.ChangeComment               	,
							PC.UpdateNumber                	,
							PC.HistoryDataChangeDate       
					FROM 	' + @varLSPrefix + 'PersonCoverageHistory AS PC
							INNER JOIN ' + @varLSPrefix + 'Employers 	AS 	E		ON	E.[EmployersID]		=	PC.[EmployersID]
							INNER JOIN ' + @varLSPrefix + 'Products		AS	PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																					AND	PROD.[ProductsID]	=	PC.[ProductsID]
																					AND	PROD.[EmployerKey]	=	' + @vcProductBAFFCode + '
					WHERE	E.[EmployerKey] = 	' + CAST(@intEmployersID AS varchar) + '
					AND		PC.[PersonsID]	=	' + CAST(@iPersonsID AS varchar) + '
					AND		PC.[eeCoverageLevelsID]	=	' + CAST(@ieeCoverageLevelsID AS varchar) + '
					ORDER BY
							PC.[UpdateNumber] DESC
					'
				-- QC #100574
				-- Removed due to Linked-Server removal & DP conversion
				-- COBRA updates done using mapExecuteStatements

/*
				Insert into #PersonCoverageHistory
						(
							PersonsCoverageID			,
							PersonsID        			,
							ProductsID       			,
							OptionsID        			,
							EmployersID         		,
							eeCoverageLevelsID  		,
							CoverageBeginDate   		,
							CoverageChangeDate  		,
							CoverageEndDate     		,
							TerminationAssignmentDate	,
							ProductStartDate            ,
							CarrierStartDate            ,
							CarrierTerminationDate      ,
							ProdOptCovTerminationDate   ,
							CoverageCostChangeDate      ,
							PseudoSSN                   ,  
							eeElectionTypeID            ,
							eeEventID                   ,
							EventDate                   ,
							PCPName1                    ,   
							PCPName2                    ,    
							EstPCP1Patient              ,
							EstPCP2Patient              ,

							AssignmentDate              ,
							PayPeriodCostPre            ,
							PayPeriodCostPost           ,
							GoalAmount                  ,
							MonthlyCostPre              ,
							MonthlyCostPost             ,
							MonthlyPremium              ,
							Volume                      ,
							EmployerKey                 ,
							Rate                        ,
							RatePer                     ,
							TaxFlag                     ,
							BillingCode                 ,
							ReasonID                    ,
							ReasonText                  ,
							PriorCoverageMonth          ,
							DataChangeDate              ,
							AuditLogonID                ,
							Credits                     ,
							OriginalVolume              ,
							VolumeAge                   ,
							PaidThroughDate             ,
							ChangeComment               ,
							UpdateNumber                ,
							HistoryDataChangeDate       
						)

				-- PRINT @vcSQL
				*/
				
				--EXEC(@vcSQL)
			END


			IF @@ERROR != 0 
				BEGIN
					SET		@intError = 22
					GOTO 	ERRORHANDLER
				END


			FETCH NEXT FROM Csr INTO @iPersonsID, @vcProductBAFFCode, @ieeCoverageLevelsID

		END
		
		CLOSE Csr
		DEALLOCATE Csr	


		/************************************************************
				Update PERSON Medical Data 
		************************************************************/
		UPDATE	DO
		SET		[MedicalPlan] 				= 	OPT.[EmployerKey],
				[MedicalCoverageLevel] 		= 	PC.[eeCoverageLevelsID],
				[MedicalMonthlyPremium] 	= 	PC.[MonthlyPremium]
		FROM 	DataOutNorthsideC11COBRASubscriber AS DO
				INNER JOIN #PersonCoverageHistory AS PC			ON 	PC.PersonsID 				= 	DO.PersonsID
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PC.ProductsID
				INNER JOIN camOptions AS OPT					
																ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
																AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN PersonDependentCobraCoverage45 PDCC	
																ON	PDCC.PersonsID 				= 	PC.PersonsID
																AND	PDCC.ProductsID 			= 	PC.ProductsID
		WHERE 	DO.mapJobsID 			= 	@intJobsID
		AND		DO.[MedicalCoverageEndDate] IS NOT NULL
		AND		DO.[MedicalPlan] IS NULL
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))								-- 1	==	Medical
																						-- 72	==	Retiree Medical


		IF @@ERROR != 0 
			BEGIN
				SET 	@intError = 17
				GOTO 	ERRORHANDLER
			END


		/************************************************************
				Update PERSON Dental Data 
		************************************************************/
		UPDATE	DO
		SET		[DentalPlan] 			= 	OPT.[EmployerKey],
				[DentalCoverageLevel] 	= 	PC.[eeCoverageLevelsID],
				[DentalMonthlyPremium] 	= 	PC.[MonthlyPremium]
		FROM 	DataOutNorthsideC11COBRASubscriber AS DO
				INNER JOIN #PersonCoverageHistory AS PC			ON 	PC.PersonsID 				= 	DO.PersonsID
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PC.ProductsID
				INNER JOIN camOptions AS OPT					
																ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
																AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN PersonDependentCobraCoverage45 PDCC	
																ON	PDCC.PersonsID 				= 	PC.PersonsID
																AND	PDCC.ProductsID 			= 	PC.ProductsID
		WHERE 	DO.mapJobsID 			= 	@intJobsID
		AND		DO.[DentalCoverageEndDate] IS NOT NULL
		AND		DO.[DentalPlan] IS NULL
		AND		(CAST(PROD.EmployerKey AS int) = 2)										-- 2	==	Dental


		IF @@ERROR != 0 
			BEGIN
				SET 	@intError = 18
				GOTO 	ERRORHANDLER
			END


		/************************************************************
				Update PERSON Vision Data 
		************************************************************/
		UPDATE	DO
		SET		[VisionPlan] 			= 	OPT.[EmployerKey],
				[VisionCoverageLevel] 	= 	PC.[eeCoverageLevelsID],
				[VisionMonthlyPremium] 	= 	PC.[MonthlyPremium]
		FROM 	DataOutNorthsideC11COBRASubscriber AS DO
				INNER JOIN #PersonCoverageHistory AS PC			ON 	PC.PersonsID 				= 	DO.PersonsID
				INNER JOIN camProducts AS PROD					
																ON	PROD.ProductsID 			= 	PC.ProductsID
				INNER JOIN camOptions AS OPT					
																ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
																AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN PersonDependentCobraCoverage45 PDCC	
																ON	PDCC.PersonsID 				= 	PC.PersonsID
																AND	PDCC.ProductsID 			= 	PC.ProductsID
		WHERE 	DO.mapJobsID 			= 	@intJobsID
		AND		DO.[VisionCoverageEndDate] IS NOT NULL
		AND		DO.[VisionPlan] IS NULL
		AND		(CAST(PROD.EmployerKey AS int) = 3)										-- 3	==	Vision


		IF @@ERROR != 0 
			BEGIN
				SET 	@intError = 19
				GOTO 	ERRORHANDLER
			END
			
			
			
					
		DROP TABLE #PersonCoverageHistory
	END --IF @iCount > 0
			
			
DROP TABLE #tmp
	
	
/********************************************************
	Update Subscriber records where Qualified Event Date is NULL
	AND	the Event ID was 9 - Loss of Eligible Dependent (C)
********************************************************/

UPDATE	DOE
SET		DOE.[EventDate] = DOD.[EventDate]
FROM	DataOutNorthsideC11COBRASubscriber DOE
		INNER JOIN	DataOutNorthsideC11COBRADependent DOD 	ON	DOE.[mapJobsID] 				=	DOD.[mapJobsID]
															AND	DOE.[PersonsID] 				=	DOD.[PersonsID]
															AND	DOE.[DependentsMapperID]	  	IS NULL
															AND	DOE.[EventDate]					IS NULL
		INNER JOIN Persons45 AS P							ON	P.[mapJobsID]					=	DOE.[mapJobsID]
															AND	P.[PersonsID]					=	DOE.[PersonsID]
		INNER JOIN Dependents45 AS D 						ON 	D.[mapJobsID] 					= 	P.[mapJobsID]
															AND	D.PersonsID 					= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 		ON 	PDCC.[mapJobsID] 				= 	P.[mapJobsID]
															
															AND	PDCC.PersonsID 					= 	P.PersonsID
															AND PDCC.DependentsID				IS	NOT NULL
															AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
WHERE	DOE.[mapJobsID]	= @intJobsID
AND		PDCC.[eeEventsID] In (9)


/********************************************************
	TD #1129
		Loss of Eligible dependent needs employee records populated with Medical Plan, coverage level, Dental plan, coverage level
		Vision Plan, Coverage level.
	TD #3498
		Added eeEventsID 11, 98 to this list
********************************************************/
/********************************************************
	Medical
********************************************************/

UPDATE	DOE
SET		DOE.[MedicalPlan]			=	OPT.[EmployerKey],
		DOE.[MedicalCoverageLevel]	=	PDCC.[eeCoverageLevelsID],
		DOE.[MedicalMonthlyPremium] = 	PC.[MonthlyPremium],
		DOE.[MedicalCoverageEndDate] = 	PDCC.[CoverageEndDate],
		DOE.[TableRecordIDMedical]	=	PDCC.[TableRecordID]
FROM	DataOutNorthsideC11COBRASubscriber DOE
		INNER JOIN	DataOutNorthsideC11COBRADependent DOD	ON	DOD.[mapJobsID] 				=	DOE.[mapJobsID]
															AND	DOD.[PersonsID] 				=	DOE.[PersonsID]
															AND	DOE.[DependentsMapperID]	  	IS NULL
		INNER JOIN Persons45 AS P							ON	P.[mapJobsID]					=	DOE.[mapJobsID]
															AND	P.[PersonsID]					=	DOE.[PersonsID]
		INNER JOIN Dependents45 AS D 						ON 	D.[mapJobsID] 					= 	P.[mapJobsID]
															AND	D.PersonsID 					= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 		ON 	PDCC.[mapJobsID] 				= 	P.[mapJobsID]
															
															AND	PDCC.PersonsID 					= 	P.PersonsID
															AND PDCC.DependentsID				IS	NOT NULL
															AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 PC	 					ON 	PC.[mapJobsID] 					= 	P.[mapJobsID]
															AND PC.[PersonsID] 					= 	P.[PersonsID] 
															AND PC.[ProductsID]					=	PDCC.[ProductsID]		
															AND	PC.[OptionsID]					=	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD						
															ON	PROD.[ProductsID] 				= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]				IN	('1','72')
		INNER JOIN camOptions AS OPT						
															ON	OPT.[ProductsID] 				= 	PDCC.[ProductsID]
															AND OPT.[OptionsID] 				= 	PDCC.[OptionsID]														
WHERE	DOE.[mapJobsID]	= @intJobsID
AND		PDCC.[eeEventsID] In (9,11,98)


/********************************************************
	Dental
	
	TD #3498
	Added eeEventsID 11, 98 to this list
********************************************************/
UPDATE	DOE
SET		DOE.[DentalPlan]			=	OPT.[EmployerKey],
		DOE.[DentalCoverageLevel]	=	PDCC.[eeCoverageLevelsID],
		DOE.[DentalMonthlyPremium] = 	PC.[MonthlyPremium],
		DOE.[DentalCoverageEndDate] = 	PDCC.[CoverageEndDate]
FROM	DataOutNorthsideC11COBRASubscriber DOE
		INNER JOIN	DataOutNorthsideC11COBRADependent DOD	ON	DOD.[mapJobsID] 				=	DOE.[mapJobsID]
															AND	DOD.[PersonsID] 				=	DOE.[PersonsID]
															AND	DOE.[DependentsMapperID]	  	IS NULL
		INNER JOIN Persons45 AS P							ON	P.[mapJobsID]					=	DOE.[mapJobsID]
															AND	P.[PersonsID]					=	DOE.[PersonsID]
		INNER JOIN Dependents45 AS D 						ON 	D.[mapJobsID] 					= 	P.[mapJobsID]
															AND	D.PersonsID 					= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 		ON 	PDCC.[mapJobsID] 				= 	P.[mapJobsID]
															
															AND	PDCC.PersonsID 					= 	P.PersonsID
															AND PDCC.DependentsID				IS	NOT NULL
															AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 PC	 					ON 	PC.[mapJobsID] 					= 	P.[mapJobsID]
															AND PC.[PersonsID] 					= 	P.[PersonsID] 
															AND PC.[ProductsID]					=	PDCC.[ProductsID]		
															AND	PC.[OptionsID]					=	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD						
															ON	PROD.[ProductsID] 				= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]				=	'2'
		INNER JOIN camOptions AS OPT						
															ON	OPT.[ProductsID] 				= 	PDCC.[ProductsID]
															AND OPT.[OptionsID] 				= 	PDCC.[OptionsID]
WHERE	DOE.[mapJobsID]	= @intJobsID
AND		PDCC.[eeEventsID] In (9,11,98)


/********************************************************
	Vision
	
	TD #3498
		Added eeEventsID 11, 98 to this list	
********************************************************/
UPDATE	DOE
SET		DOE.[VisionPlan]			=	OPT.[EmployerKey],
		DOE.[VisionCoverageLevel]	=	PDCC.[eeCoverageLevelsID],
		DOE.[VisionMonthlyPremium] = 	PC.[MonthlyPremium],
		DOE.[VisionCoverageEndDate] = 	PDCC.[CoverageEndDate]
FROM	DataOutNorthsideC11COBRASubscriber DOE
		INNER JOIN	DataOutNorthsideC11COBRADependent DOD	ON	DOD.[mapJobsID] 				=	DOE.[mapJobsID]
															AND	DOD.[PersonsID] 				=	DOE.[PersonsID]
															AND	DOE.[DependentsMapperID]	  	IS NULL
		INNER JOIN Persons45 AS P							ON	P.[mapJobsID]					=	DOE.[mapJobsID]
															AND	P.[PersonsID]					=	DOE.[PersonsID]
		INNER JOIN Dependents45 AS D 						ON 	D.[mapJobsID] 					= 	P.[mapJobsID]
															AND	D.PersonsID 					= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 		ON 	PDCC.[mapJobsID] 				= 	P.[mapJobsID]
															
															AND	PDCC.PersonsID 					= 	P.PersonsID
															AND PDCC.DependentsID				IS	NOT NULL
															AND ISNULL(PDCC.DependentsID, '')	= 	D.DependentsID
		INNER JOIN PersonCoverage45 PC	 					ON 	PC.[mapJobsID] 					= 	P.[mapJobsID]
															AND PC.[PersonsID] 					= 	P.[PersonsID] 
															AND PC.[ProductsID]					=	PDCC.[ProductsID]		
															AND	PC.[OptionsID]					=	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD						
															ON	PROD.[ProductsID] 				= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]				=	'3'
		INNER JOIN camOptions AS OPT						
															ON	OPT.[ProductsID] 				= 	PDCC.[ProductsID]
															AND OPT.[OptionsID] 				= 	PDCC.[OptionsID]														
WHERE	DOE.[mapJobsID]	= @intJobsID
AND		PDCC.[eeEventsID] In (9,11,98)


/************************************************************
		Update PERSON Medical Data 
************************************************************/
UPDATE	DO
SET		[MedicalPlan] 				= 	OPT.[EmployerKey],
		[MedicalCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[MedicalProductStartDate] 	= 	PC.[ProductStartDate],
		[MedicalCoverageEndDate] 	= 	
			CASE
				WHEN PDCC.[eeEventsID] IN (9, 11) THEN PC.[CoverageEndDate]
				ELSE PDCC.[CoverageEndDate]
			END,
		[MedicalMonthlyPremium] 	= 	PC.[MonthlyPremium],
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID 			= 	@intJobsID
AND		CEL.[LocationFlag] 		= 	0
AND		PDCC.DependentsID 		IS 	NULL
AND		PC.CoverageBeginDate 	!= 	PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))									-- 1	==	Medical
																					-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Dental Data 
************************************************************/
UPDATE	DO
SET		[DentalPlan] 				= 	OPT.[EmployerKey],
		[DentalCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[DentalProductStartDate] 	= 	PC.[ProductStartDate],
		[DentalCoverageEndDate] 	= 	
			CASE
				WHEN PDCC.[eeEventsID] IN (9, 11) THEN PC.[CoverageEndDate]
				ELSE PDCC.[CoverageEndDate]
			END,
		[DentalMonthlyPremium] 		= 	PC.[MonthlyPremium],
		[TableRecordIDDental] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 2)										-- 2	==	Dental


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Vision Data 
************************************************************/
UPDATE	DO
SET		[VisionPlan] 				= 	OPT.[EmployerKey],
		[VisionCoverageLevel] 		= 	CL.[eeCoverageLevelsID],
		[VisionProductStartDate] 	= 	PC.[ProductStartDate],
		[VisionCoverageEndDate] 	= 	
			CASE
				WHEN PDCC.[eeEventsID] IN (9, 11) THEN PC.[CoverageEndDate]
				ELSE PDCC.[CoverageEndDate]
			END,
		[VisionMonthlyPremium] 		= 	PC.[MonthlyPremium],
		[TableRecordIDVision] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 3)										-- 3	==	Vision


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON HCFSA Data 
************************************************************/
UPDATE	DO
SET		[HealthCareFSA] = 
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN 'SBS'
				ELSE Null
			END,
		[PayPeriodCost] = 
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) AS varchar)
			END,
		[NbOfPayChecks]	= CAST(Pay.[NbOfPayChecks] AS varchar),                 -- [NbOfPayChecks]
		[OrgField2ID] = OFV.[EmployerKey],                                       -- [OrgField2ID]
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID]			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID 			= 	PC.eeEventID
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
		INNER JOIN camPayCycle AS Pay					ON 	Pay.[PayCycleID] 			= 	P.[PayCycleID]
		INNER JOIN PersonOrgValue45 AS POV				
														ON	POV.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OFV			
														ON	OFV.[OrgFieldID] 			= 	POV.[OrgField2ID]
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		PDCC.DependentsID IS NULL
AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 19)									-- 19	==	HCFSA


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Medical Data 
************************************************************/
UPDATE	DO
SET		[MedicalProductStartDate] 	= 	PC.[ProductStartDate],
		[MedicalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			=	DO.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND	DC.DependentsID				=	PDCC.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID

WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) IN (1, 72))								-- 1	==	Medical
																				-- 72	==	Retiree Medical


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Dental Data 
************************************************************/
UPDATE	DO
SET		[DentalProductStartDate] 	= 	PC.[ProductStartDate],
		[DentalCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDDental] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			=	DO.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND	DC.DependentsID				=	PDCC.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 2)								-- 2	==	Dental


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update DEPENDENT Vision Data 
************************************************************/
UPDATE	DO
SET		[VisionProductStartDate] 	= 	PC.[ProductStartDate],
		[VisionCoverageEndDate] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDVision] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			=	DO.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND	DC.DependentsID				=	PDCC.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 3)								-- 3	==	Vision


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON EventDate
************************************************************/
UPDATE	DO
SET		[EventDate]	=	
			CASE 
				WHEN PDCC.[eeEventsID] IN (9, 11, 98) THEN	dbo.mapMax3Date(
																			CAST([MedicalCoverageEndDate] AS datetime),
																			CAST([DentalCoverageEndDate] AS datetime),
																			CAST([VisionCoverageEndDate] AS datetime)
																		)
				ELSE (
						SELECT	MAX(PDCC.[EventDate])
						FROM	PersonDependentCobraCoverage45 AS PDCC 	
						WHERE	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
						AND		PDCC.[PersonsID] 	= 	DO.[PersonsID]
						AND		PDCC.[DependentsID]	IS	NULL
						)
			END
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID]	IS	NULL
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update Dependent EventDate
************************************************************/
UPDATE	DO
SET		[EventDate]	=	
			CASE 
				WHEN PDCC.[eeEventsID] IN (9, 11, 98) THEN	dbo.mapMax3Date(
																			CAST([MedicalCoverageEndDate] AS datetime),
																			CAST([DentalCoverageEndDate] AS datetime),
																			CAST([VisionCoverageEndDate] AS datetime)
																		)
				ELSE (
						SELECT	MAX(PDCC.[EventDate])
						FROM	PersonDependentCobraCoverage45 AS PDCC 	
						WHERE	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
						AND		PDCC.[PersonsID] 	= 	DO.[PersonsID]
						AND		PDCC.[DependentsID]	=	ISNULL(DO.[DependentsID], 0)
						)
			END
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID]	IS	NOT NULL
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
	TD #2040 - Null out Prod 1, Option 15 (not sending it)
	For both Employee and Dependent
	
	TD #3380 - Do not send Opt 28 also
*************************************************************/

UPDATE	DO
SET		[MedicalPlan] 				= 	NULL,
		[MedicalCoverageLevel] 		= 	NULL,
		[MedicalProductStartDate] 	= 	NULL,
		[MedicalCoverageEndDate] 	= 	NULL,
		[MedicalMonthlyPremium] 	= 	NULL,
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRASubscriber AS DO
		INNER JOIN Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														


														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL			ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
WHERE 	P.mapJobsID 			= 	@intJobsID
AND		CEL.[LocationFlag] 		= 	0
AND		PDCC.DependentsID 		IS 	NULL
AND		PC.CoverageBeginDate 	!= 	PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 1)										-- 1	==	Medical
AND		(CAST(OPT.EmployerKey AS int) IN (15, 28))								-- 15	==	80K Basic Life Insurance No Medical
																				-- 28   ==  No Medical - $50,000 Basic Life Insurance Only

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[MedicalProductStartDate] 	= 	NULL,
		[MedicalCoverageEndDate] 	= 	NULL,
		[TableRecordIDMedical] 		= 	PDCC.[TableRecordID]
FROM 	DataOutNorthsideC11COBRADependent AS DO
		INNER JOIN	Persons45 AS P						ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[MapperID] 				= 	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS CEL 			
														ON	CEL.EmployersLocationID 	= 	P.EmployersLocationID
		INNER JOIN Dependents45 AS D 					ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
														
														AND	PDCC.PersonsID 				= 	P.PersonsID
														AND PDCC.DependentsID			=	DO.DependentsID
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														
														AND	PC.PersonsID 				= 	P.PersonsID
														AND PC.PersonsID 				= 	PDCC.PersonsID
														AND	PC.ProductsID 				= 	PDCC.ProductsID
														AND PC.OptionsID 				= 	PDCC.OptionsID
		INNER JOIN DependentCoverage45 AS DC 			ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND	DC.DependentsID				=	PDCC.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD					
														ON	PROD.ProductsID 			= 	PDCC.ProductsID
		INNER JOIN camOptions AS OPT					
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]

WHERE 	P.mapJobsID = @intJobsID
AND		CEL.[LocationFlag] = 0
AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical
AND		(CAST(OPT.EmployerKey AS int) IN (15, 28))						-- 15	==	80K Basic Life Insurance No Medical
																		-- 28   ==  No Medical - $50,000 Basic Life Insurance Only

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Delete the DataOutNorthsideC11COBRASubscriber Table'
			WHEN 2 	THEN 'Error There was a Problem Delete the DataOutNorthsideC11COBRADependent Table'
			WHEN 3 	THEN 'Error There was a Problem Inserting record into DataOutNorthsideC11COBRASubscriber Table'
			WHEN 4 	THEN 'Error There was a Problem Updating Medical info in DataOutNorthsideC11COBRASubscriber Table'
			WHEN 5 	THEN 'Error There was a Problem Updating Dental info in DataOutNorthsideC11COBRASubscriber Table'
			WHEN 6 	THEN 'Error There was a Problem Updating Vision info in DataOutNorthsideC11COBRASubscriber Table'
			WHEN 7 	THEN 'Error There was a Problem Updating FSA info in DataOutNorthsideC11COBRASubscriber Table'
			WHEN 8 	THEN 'Error There was a Problem Inserting record into DataOutNorthsideC11COBRADependent Table'
			WHEN 9 	THEN 'Error There was a Problem Updating Medical info in DataOutNorthsideC11COBRADependent Table'
			WHEN 10 THEN 'Error There was a Problem Updating Dental info in DataOutNorthsideC11COBRADependent Table'
			WHEN 11 THEN 'Error There was a Problem Updating Vision info in DataOutNorthsideC11COBRADependent Table'
			WHEN 12 THEN 'Error There was a Problem Updating Employee EventDate.'
			WHEN 13 THEN 'Error There was a Problem Updating Dependent EventDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
