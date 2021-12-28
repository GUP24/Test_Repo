CREATE PROCEDURE stage.sp_TrackChanges_ICW_P01_SemiMonthly_Payroll
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the SemiMonthly Payroll Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	Created		01/07/2003

History:	Hung Bui	Created		01/07/2003

			Hung Bui	Modified	01/15/2003
									Version 1.6. Remove RecordType and add NFill column

			Hung Bui	Modified	04/08/2003
									Version 1.10. More changes
									Don't pull Opt Out record. Added it back as a term record.
			Thuy Bui	Modified	08/12/2003
									Add back term record for changed record
			Thuy Bui	Modified	12/17/2003
									Version 2004.2
									Section 6.3.2
			Thuy Bui	Modified	02/16/2004
									No termination records are to be sent when the employee terminates employment
			R. Collins	Modified	09/24/2004
									New ISD State change logic section 6.3.3.1
			Thuy Bui	10/25/2004	Correct bug regarding CoverageEndDate for SLF product.
			
			Thuy Bui	12/31/2004	Err records that have ProductsID = 5 and OptionsID = 2
			
			Thuy Bui	01/06/2005	Sending termination record using Archive table instead of ArchiveHistory
									Correction regarding FlexID change
									
			Thuy Bui	06/08/2005	TD #4148
									But on the ISD it states: 
									Records for STD and LTD should only be sent on initial enrollments or when the 
									product terms due to benefits ineligibility.
									
			Thuy Bui	06/23/2005	Document Revision #2005.05
									Revised by:  Connie Chang
									On: 06/22/2005
									Details: Updating logic when Class changes but the options stay the same. 
									Class Change Date ( not event date) should be used for the termination date of the 
									old Flex ID and Class Change Date + 1 should be used for the effective date of the 
									new Flex ID. 
									
									Cleaned up code to make it clearer.

			Thuy Bui	07/01/2005	Document Revision #2005.06
									Revised by:  Connie Chang
									On: 06/30/2005
									Details: Updating logic when Class changes but the options stay the same: If it was 
									only the Class that changed, and the Option remained the same, then the effective 
									date should be first of the month following the Class Change Date for the new Flex ID.
									The termination date of the old Flex ID should be the end of the month of the Class 
									Change Date. 
									
									Updated Appendix A with flex id values.

			Thuy Bui	07/12/2005	Connie Chang <cchang>, 7/11/2005: 
									I talked to Carley - if the effective date changes, then she does want a record to be 
									sent even if the Flex ID does not change.

									How about this logic if the changed record has a different effective date than in the 
									Archives and the event id = 29 and the event date is within the last 14 days - then 
									include on the file?
									
			Thuy Bui	08/25/2005	Per td #4675, there are records marked as changed because there are 2 records of the
									same product but different option. We need to mark record as send only if the track
									changes flag for a field set and one of those field changed w/ the same product & option

UPDATE	DO
SET	[ActionFlag] = NULL
FROM	DataOutICWP01Payroll AS DO
	INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID] 						= 	DO.[mapJobsID]
							AND	ADO.[MapperID]							=	DO.[MapperID]
							AND ISNULL(ADO.[ProductsID], '''') 			= 	ISNULL(DO.[ProductsID], '''') 
							AND ISNULL(ADO.[OptionsID], '''') 			= 	ISNULL(DO.[OptionsID], '''') 
							AND ISNULL(ADO.[EmployeeSSN], '''') 		= 	ISNULL(DO.[EmployeeSSN], '''') 
							AND ISNULL(ADO.[CoverageBeginDate], '''') 	= 	ISNULL(DO.[CoverageBeginDate], '''') 
							AND ISNULL(ADO.[CoverageEndDate], '''') 	= 	ISNULL(DO.[CoverageEndDate], '''') 
							AND ISNULL(ADO.[Code], '''') 				= 	ISNULL(DO.[Code], '''') 
							AND ISNULL(ADO.[CoverageLevel], '''') 		= 	ISNULL(DO.[CoverageLevel], '''') 
							AND ISNULL(ADO.[Basis], '''') 				= 	ISNULL(DO.[Basis], '''') 
							AND ISNULL(ADO.[CostAnnual], '''') 			= 	ISNULL(DO.[CostAnnual], '''') 
							AND ISNULL(ADO.[CostPerPay], '''') 			= 	ISNULL(DO.[CostPerPay], '''') 
							AND ISNULL(ADO.[EEBasis], '''') 			= 	ISNULL(DO.[EEBasis], '''') 
							AND ISNULL(ADO.[PreCalc], '''') 			= 	ISNULL(DO.[PreCalc], '''') 
WHERE	DO.[mapJobsID] = 333
AND	ISNULL(DO.[ActionFlag], '') = 'C'

			Thuy Bui	10/11/2005	Added tighter joins to "07/12/2005	Connie Chang <cchang>, 7/11/2005: " logic
			
			Thuy Bui	10/24/2005	TD #328 
									"Per ISD: ICW wants a term record whenever a Flex ID (ENFLXIDBB) changes, the 
									Coverage Level (ENLEVEL) changes, the volume for Supplemental Life changes, or 
									a benefit is termed. 
									Added "ADO.[eeCoverageLevelsID] 	!= 	DO.[eeCoverageLevelsID]" to adding Medical 
									termination record logic

									
Notes:		

Sample:

exec 	sp_TrackChanges_ICW_P01_SemiMonthly_Payroll 25, 333, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 333
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT
		

/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause = 
										' 
										AND ISNULL(A.[ProductsID], '''') 	= 	ISNULL(B.[ProductsID], '''') 
									  	',
									@intAddBackTerm 	= 0,
									@intAddBackChange 	= 0


/*********************************************
		Flex ID's are determined using both Class and Option, so a change to either of those fields could result in a 
		Flex ID change. 
		
		If the Flex ID is changed, there should be one record terming the old Flex ID, and one record making effective 
		the new Flex ID. 
		
		If the Option was changed, there should be a CoverageEndDate and a new CoverageBeginDate to pull from the system. 
		
		If it was only the Class that changed, and the Option remained the same, then the effective date should be first 
		of the month following the Class Change Date for the new Flex ID.  The termination date of the old Flex ID should
		be the end of the month of the Class Change Date. 
		
		Exception:  When the class change from an eligible class (1, 2, 4, 5, 6) to a non eligible class (3). 
		In this case you would send new records terminating the benefits only.
		
		If only the State changes then the effective date should be the first of the month following the 
		AddressChangeDate. The termination of the old record should be the New Effective Date - 1.
*********************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				ADO.[mapEmployersID],                                           	-- [mapEmployersID]
				ADO.[mapJobsID],                                                	-- [mapJobsID]
				 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[ProductsID],                                                   -- [ProductsID]
				ADO.[OptionsID],                                                    -- [OptionsID]
				ADO.[ClassID],                                                      -- [ClassID]
				ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				ADO.[Volume],                                                       -- [Volume]
				ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
				ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
				ADO.[State],                                                        -- [State]
				ADO.[DependentsCount],                                              -- [DependentsCount]
				ADO.[OptionsID14],                                                  -- [OptionsID14]
				ADO.[OptionsID16],                                                  -- [OptionsID16]
				ADO.[OptionsID18],                                                  -- [OptionsID18]
				ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
				ADO.[GoalAmount],                                                   -- [GoalAmount]
				ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
				ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				CASE
					WHEN	ISNULL(ADO.[OptionsID], '')	!=	ISNULL(DO.[OptionsID], '') THEN 
								ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
					ELSE
						CASE
							WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
										[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
							ELSE	
								CASE
									WHEN	ISNULL(ADO.[State], '')	!=	ISNULL(DO.[State], '') THEN
												DATEADD(d, -1, dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate]))
									ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
								END
						END
				END,                                       						-- [CoverageEndDate]
				ADO.[Code],                                                         -- [Code]
				ADO.[CoverageLevel],                                                -- [CoverageLevel]
				ADO.[Basis],                                                        -- [Basis]
				ADO.[CostAnnual],                                                   -- [CostAnnual]
				ADO.[CostPerPay],                                                   -- [CostPerPay]
				ADO.[EEBasis],                                                      -- [EEBasis]
				ADO.[PreCalc],                                                      -- [PreCalc]
				ADO.[EELASTNAME],													-- [EELASTNAME],
				ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
				ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
				Null,       			-- [ErrorFlag]
				'TC'                                                            	-- [ActionFlag]
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll 	AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 		= 	DO.[MapperID]
																AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																AND	(
																		ADO.[Code] 					!= 	DO.[Code] OR
																		ADO.[eeCoverageLevelsID] 	!= 	DO.[eeCoverageLevelsID]
																	)
				INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																AND	P.[MapperID]		=	DO.[PersonsMapperID]
				INNER JOIN PersonCoverage45				AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
																AND	PC.[EmployersID]	=	P.[EmployersID]
																AND	PC.[PersonsID]		=	P.[PersonsID]
				INNER JOIN camProducts 					AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																AND	PROD.[EmployerKey]	=	DO.[ProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ProductsID], '') NOT IN ('2', '13', '14', '16', '18', 'SLF')
		)


/*********************************************
		ProductID 2, OptionID 1, 2 or 99
		There should ONLY be a record sent for this product when the coverage level changes 
		(do not send a new record if the option id changes and there is no coverage level change). 
		There will be a termination record for the old coverage level and a new record for the new coverage level. 
		Since Option 99 has a coverage level of 0 or null, it can be treated like Option 1 and 2. 
*********************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				ADO.[mapEmployersID],                                           	-- [mapEmployersID]
				ADO.[mapJobsID],                                                	-- [mapJobsID]
				 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[ProductsID],                                                   -- [ProductsID]
				ADO.[OptionsID],                                                    -- [OptionsID]
				ADO.[ClassID],                                                      -- [ClassID]
				ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				ADO.[Volume],                                                       -- [Volume]
				ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
				ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
				ADO.[State],                                                        -- [State]
				ADO.[DependentsCount],                                              -- [DependentsCount]
				ADO.[OptionsID14],                              -- [OptionsID14]
				ADO.[OptionsID16],                                                  -- [OptionsID16]
				ADO.[OptionsID18],                                                  -- [OptionsID18]
				ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
				ADO.[GoalAmount],                                                   -- [GoalAmount]
				ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
				ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				CASE
					WHEN	ISNULL(ADO.[OptionsID], '')	!=	ISNULL(DO.[OptionsID], '') THEN 
								ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
					ELSE
						CASE
							WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
										[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
							ELSE	
								CASE
									WHEN	ISNULL(ADO.[State], '')	!=	ISNULL(DO.[State], '') THEN
												DATEADD(d, -1, dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate]))
									ELSE	
										CASE
											WHEN	ISNULL(ADO.[CoverageLevel], '')	!=	ISNULL(DO.[CoverageLevel], '') THEN
														DATEADD(d, -1, DO.[CoverageChangeDate])
											ELSE DATEADD(d, -1, DO.[CoverageBeginDate])
										END
								END
						END
				END,                                       						-- [CoverageEndDate]
				ADO.[Code],                                                         -- [Code]
				ADO.[CoverageLevel],                                                -- [CoverageLevel]
				ADO.[Basis],                                                        -- [Basis]
				ADO.[CostAnnual],                                                   -- [CostAnnual]
				ADO.[CostPerPay],                                                   -- [CostPerPay]
				ADO.[EEBasis],                                                      -- [EEBasis]
				ADO.[PreCalc],                                                      -- [PreCalc]
				ADO.[EELASTNAME],													-- [EELASTNAME],
				ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
				ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
				Null,                                                    			-- [ErrorFlag]
				'TC'                                                            	-- [ActionFlag]
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 		= 	DO.[MapperID]
																AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																AND	(
																			ADO.[Code] 			!= 	DO.[Code]
																		OR	ADO.[CoverageLevel] !=	DO.[CoverageLevel]
																	)
				INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																AND	P.[MapperID]		=	DO.[PersonsMapperID]
				INNER JOIN PersonCoverage45				AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
																AND	PC.[EmployersID]	=	P.[EmployersID]
																AND	PC.[PersonsID]		=	P.[PersonsID]
				INNER JOIN camProducts 					AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																AND	PROD.[EmployerKey]	=	DO.[ProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ProductsID], '') = '2'
		)


/*********************************************
		ProductID 13, OptionID 6, 7, 8, 9 or 10 – Automatic Benefit

		A termination record must be sent when the Flex ID changes because dependents are added or removed, 
		note: dependents are NOT linked to this product. The termination date should be set to file send date - 1. 
		The effective date should be set to the file send date.
*********************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				ADO.[mapEmployersID],                                           	-- [mapEmployersID]
				ADO.[mapJobsID],                                                	-- [mapJobsID]
				 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[ProductsID],                                                   -- [ProductsID]
				ADO.[OptionsID],                                                    -- [OptionsID]
				ADO.[ClassID],                                                      -- [ClassID]
				ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				ADO.[Volume],                                                       -- [Volume]
				ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
				ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
				ADO.[State],                                                        -- [State]
				ADO.[DependentsCount],                                              -- [DependentsCount]
				ADO.[OptionsID14],                                                  -- [OptionsID14]
				ADO.[OptionsID16],                                                  -- [OptionsID16]
				ADO.[OptionsID18],                                                  -- [OptionsID18]
				ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
				ADO.[GoalAmount],                                                   -- [GoalAmount]
				ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
				ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				CASE
					WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
								[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
					WHEN	ISNULL(ADO.[DependentsCount], '')	!=	ISNULL(DO.[DependentsCount], '') THEN
								DATEADD(d, -1, GETDATE())
					ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
				END,                                       							-- [CoverageEndDate]
				ADO.[Code],                                                         -- [Code]
				ADO.[CoverageLevel],                                                -- [CoverageLevel]
				ADO.[Basis],                                                        -- [Basis]
				ADO.[CostAnnual],                                                   -- [CostAnnual]
				ADO.[CostPerPay],                                                   -- [CostPerPay]
				ADO.[EEBasis],                                                      -- [EEBasis]
				ADO.[PreCalc],                                                      -- [PreCalc]
				ADO.[EELASTNAME],													-- [EELASTNAME],
				ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
				ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
				Null,                     			-- [ErrorFlag]
				'TC'                                                            	-- [ActionFlag]
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll 	AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 		= 	DO.[MapperID]
																AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																AND	ADO.[Code] 			!= 	DO.[Code]
				INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																AND	P.[MapperID]		=	DO.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ProductsID], '') = '13'
		)


/*********************************************
		Volume Changes - When the total Volume changes on Flex ID 100440 (Supplement Life Product IDs 14, 16 and 18), 
		there should be a termination record sent for the old volume amount and the termination date should be 1 day 
		prior to begin date on the new record.

		Do not send product 6 (LTD) and 13 (Company Paid Life) if salary changed (detected by Volume change) and class 
		value remains within the same group (i.e. "Employee Site" (4, 5) or non "Employee Site" (1, 2, 6)).
*********************************************/
INSERT	INTO DataOutICWP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProductsID],
		[OptionsID],
		[ClassID],
		[eeCoverageLevelsID],
		[Volume],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[State],
		[DependentsCount],
		[OptionsID14],
		[OptionsID16],
		[OptionsID18],
		[ProductPlanStartDate],
		[GoalAmount],
		[EmployeeSSN],
		[CoverageBeginDate],
		[CoverageEndDate],
		[Code],
		[CoverageLevel],
		[Basis],
		[CostAnnual],
		[CostPerPay],
		[EEBasis],
		[PreCalc],
		[EELASTNAME],
		[EEFIRSTNAME],
		[CoverageChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				ADO.[mapEmployersID],                                           	-- [mapEmployersID]
				ADO.[mapJobsID],                                                	-- [mapJobsID]
				 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				ADO.[PersonsID],                                                    -- [PersonsID]
				ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
				ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
				ADO.[MapperID],                                                     -- [MapperID]
				ADO.[ProductsID],                                                   -- [ProductsID]
				ADO.[OptionsID],                                                    -- [OptionsID]
				ADO.[ClassID],                                                      -- [ClassID]
				ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				ADO.[Volume],                                                       -- [Volume]
				ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
				ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
				ADO.[State],                                                        -- [State]
				ADO.[DependentsCount],                                              -- [DependentsCount]
				ADO.[OptionsID14],                                                  -- [OptionsID14]
				ADO.[OptionsID16],                                                  -- [OptionsID16]
				ADO.[OptionsID18],                                                  -- [OptionsID18]
				ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
				ADO.[GoalAmount],                                                   -- [GoalAmount]
				ADO.[EmployeeSSN],                     -- [EmployeeSSN]
				ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				CASE
					WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
								[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
					ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
				END,                                       							-- [CoverageEndDate]
				ADO.[Code],                                                         -- [Code]
				ADO.[CoverageLevel],                                                -- [CoverageLevel]
				ADO.[Basis],                                                        -- [Basis]
				ADO.[CostAnnual],                                                   -- [CostAnnual]
				ADO.[CostPerPay],                                                   -- [CostPerPay]
				ADO.[EEBasis],                                                      -- [EEBasis]
				ADO.[PreCalc],                                                      -- [PreCalc]
				ADO.[EELASTNAME],													-- [EELASTNAME],
				ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
				ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
				Null,                                                    			-- [ErrorFlag]
				'TC'                                                            	-- [ActionFlag]
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																AND	ADO.[MapperID] 		= 	DO.[MapperID]
																AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																AND (
																			ADO.[Code] 	!= 	DO.[Code]
																		OR 	ADO.[Basis] != 	DO.[Basis]
																	)
				INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																AND	P.[MapperID]		=	DO.[PersonsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductsID] = 'SLF'
		)


/*********************************************
		Details: Updating logic when Class changes but the options stay the same: If it was 
		only the Class that changed, and the Option remained the same, then the effective 
		date should be first of the month following the Class Change Date for the new Flex ID.
		The termination date of the old Flex ID should be the end of the month of the Class 
		Change Date. 
*********************************************/
UPDATE	DO
SET		[CoverageBeginDate] = [dbo].[mapGetFirstOfTheMonthFollowingDate](CAST(P.[ClassDate] AS datetime))
FROM	DataOutICWP01Payroll DO
		INNER JOIN DataOutICWP01Payroll AS DOT	ON	DOT.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	DOT.[MapperID] 		= 	DO.[MapperID]
												AND DOT.[ProductsID] 	= 	DO.[ProductsID]
												AND DOT.[Code] 			!=	DO.[Code]
												AND DOT.[ClassID] 		!=	DO.[ClassID]
												AND	ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
		INNER JOIN Persons45 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
												AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'


/*********************************************
		If only the State changes then the effective date should be the first of the month following the 
		AddressChangeDate. 
		The termination of the old record should be the New Effective Date - 1.
*********************************************/
UPDATE	DO
SET		[CoverageBeginDate] = dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate])
FROM	DataOutICWP01Payroll DO
		INNER JOIN DataOutICWP01Payroll AS DOT	ON 	DOT.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	DOT.[MapperID] 		= 	DO.[MapperID]
												AND DOT.[ProductsID] 	= 	DO.[ProductsID]
												AND DOT.[State] 		!= 	DO.[State]
												AND DOT.[Code] 			!= 	DO.[Code]
												AND	ISNULL(DOT.[ActionFlag], '') 	LIKE 'T%'
		INNER JOIN Persons45 as P				ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	P.[PersonsID] 		= 	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'


/*********************************************
		ProductID 13, OptionID 6, 7, 8, 9 or 10 – Automatic Benefit

		A termination record must be sent when the Flex ID changes because dependents are added or removed, 
		note: dependents are NOT linked to this product. The termination date should be set to file send date - 1. 
		The effective date should be set to the file send date.

		Product 13 should be reported only for New Hires or when there is a change from “With Dependents” to 
		“Without Dependents” and vice versa.
*********************************************/
UPDATE	DO
SET		[CoverageBeginDate] = GETDATE()
FROM	DataOutICWP01Payroll DO
		INNER JOIN DataOutICWP01Payroll AS DOT	ON 	DOT.[mapJobsID] 		= 	DO.[mapJobsID]
												AND	DOT.[MapperID] 			= 	DO.[MapperID]
												AND DOT.[ProductsID] 		= 	DO.[ProductsID]
												AND DOT.[Code] 				!= 	DO.[Code]
												AND	DOT.[DependentsCount]	!=	DO.[DependentsCount]
												AND	ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') NOT LIKE 'T%'
AND		DO.[ProductsID] = '13'


/*********************************************
		Per Regina 20040205
		"The ENDDATEEND field for termination record has to be greater or equal to the ENDATEBEG field"
*********************************************/
UPDATE	DO
SET		[CoverageEndDate] = [CoverageBeginDate]
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL 
AND 	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
AND		DATEDIFF(d, CAST([CoverageBeginDate] AS datetime), CAST([CoverageEndDate] AS datetime)) < 0


/*********************************************
		Default Coverage End Date to today date if it is null
*********************************************/
UPDATE	DO
SET		[CoverageEndDate] = GETDATE()
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL 
AND		ISNULL([ActionFlag], '') LIKE 'T%'
AND		[CoverageEndDate] IS NULL


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWP01Payroll', 'CoverageBeginDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWP01Payroll', 'CoverageEndDate',		101


-- Terminated benefits will be included on this file once
UPDATE	DO
SET		[ErrorFlag] = 7
FROM	DataOutICWP01Payroll DO
		INNER JOIN ArchiveDataOutICWP01Payroll ADO	ON 	ADO.mapJobsID 			= 	DO.mapJobsID
													AND ADO.PersonsMapperID 	= 	DO.PersonsMapperID
													AND ADO.ProductsID 			= 	DO.ProductsID
													AND	ADO.[CoverageEndDate] 	IS 	NOT NULL
													AND	CAST(ISNULL(ADO.[CoverageEndDate], '') AS datetime) = CAST(ISNULL(DO.[CoverageEndDate], '') AS datetime)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[CoverageEndDate] IS NOT NULL


/*********************************************
		No termination records are to be sent when the employee terminates employment
*********************************************/
UPDATE	DO
SET		[ErrorFlag] = 8
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN Persons45 AS P	ON 	P.[MapperID] 		= 	DO.[MapperID]
									AND	P.[TerminationDate] IS 	NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND 	ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/************************************************************
		Err records that have ProductsID = 14, 16, or 18
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 9
FROM	DataOutICWP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductsID] IN ('14', '16', '18')
AND		DO.[ErrorFlag] IS NULL


/************************************************************
		TD #4148
		But on the ISD it states: 
		Records for STD and LTD should only be sent on initial enrollments or when the 
		product terms due to benefits ineligibility.

		ProductID 5 (STD, Option 1) & ProductID 6 (LTD) – Automatic Benefit

		Product 5 Option 2 (CA STD) should never be sent. 

		Records for STD and LTD should only be sent on initial enrollments only or when the product terms due to benefits ineligibility or when the Flex ID changes.  Do not send when salary changes and recalculations are performed.
************************************************************/
/************************************************************
		Product 5 Option 2 (CA STD) should never be sent. 
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 10
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProductsID] = '5'
AND		[OptionsID] = '2'
AND		[ErrorFlag] IS NULL


/************************************************************
		Records for STD and LTD should only be sent on initial enrollments only or when the product terms due to benefits 
		ineligibility or when the Flex ID changes. 
		
		Do not send when salary changes and recalculations are performed.
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 11
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
														AND	ADO.[MapperID]		=	DO.[MapperID]
														AND	ADO.[ProductsID]	=	DO.[ProductsID]
														AND	ADO.[Code]			=	DO.[Code]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[ProductsID] IN ('5', '6')
AND		DO.[CoverageEndDate] IS NULL


/************************************************************
		ProductID 2, OptionID 1, 2 or 99
		do not send a new record if the option id changes and there is no coverage level change
************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 12
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
														AND	ADO.[MapperID]				=	DO.[MapperID]
														AND	ADO.[ProductsID]			=	DO.[ProductsID]
														AND	ADO.[OptionsID]				!=	DO.[OptionsID]
														AND	ADO.[eeCoverageLevelsID]	=	DO.[eeCoverageLevelsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[ProductsID] = '2'
AND		DO.[CoverageEndDate] IS NULL


/************************************************************
		Term record won't have name information
		We will use the name from the current record
************************************************************/
UPDATE	DO
SET 	[EELASTNAME] = DON.[EELASTNAME],
		[EEFIRSTNAME] = DON.[EEFIRSTNAME]
FROM 	[DataOutICWP01Payroll] AS DO
		INNER JOIN [DataOutICWP01Payroll] AS DON 	ON 	DON.[mapJobsID] 	= 	DO.[mapJobsID]
													AND DON.[PersonsID] 	= 	DO.[PersonsID]
													AND DON.[ProductsID] 	= 	DO.[ProductsID]
													AND DON.[EELASTNAME] 	IS 	NOT NULL
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[EELASTNAME] IS NULL
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL


/************************************************************
		Do not send product 6 (LTD) and 13 (Company Paid Life) if salary changed (detected by Volume change) and class 
		value remains within the same group (i.e. "Employee Site" (4, 5) or non "Employee Site" (1, 2, 6)).
************************************************************/
--	Richard W Collins	11/29/04
-- 	Error Out any Product 13 records which appear due to a change in Salary (Volume)
--	Per TD #2277
--
-- 	The following code will err out any record with
--		product 6, 13
--		Salary change (this is reflect in Volume change)
--		classid does not change
--			from '1','2','3','6' 	to 	'1','2','3','6'
--			or 
--			from '4', '5'			to	'4', '5'
/* Nathan Johnson 12/21/2004 : added product 6 (LTD) to this exclusion per TD #2649 */
UPDATE	DataOutICWP01Payroll
SET		[ErrorFlag] = 13
FROM  	DataOutICWP01Payroll   DO 
		INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	DO.[MapperID] 	 	=	ADO.[MapperID] 
														AND DO.[mapJobsID]   	= 	ADO.[mapJobsID] 
														AND DO.[ProductsID]		=  	ADO.[ProductsID] 
														AND DO.[Volume]  		!= 	ADO.[Volume] 
WHERE  	DO.[mapJobsID] = @intJobsID 
AND  	DO.[ErrorFlag] IS NULL 
AND  	DO.[ProductsID] IN ('6', '13')
AND		(
				(
					DO.[ClassID] 	in ('1','2','3','6')
				AND	ADO.[ClassID] 	in ('1','2','3','6')
				)
			OR
				(
				DO.[ClassID] 		in ('4','5')
				AND	ADO.[ClassID] 	in ('4','5')
				)
		)


/**********************************************************************************************	
		Connie Chang <cchang>, 7/11/2005: 
		I talked to Carley - if the effective date changes, then she does want a record to be 
		sent even if the Flex ID does not change.

		How about this logic if the changed record has a different effective date than in the 
		Archives and the event id = 29 and the event date is within the last 14 days - then 
		include on the file?
**********************************************************************************************/
UPDATE	DO
SET		[ActionFlag] = 
			CASE
				WHEN PC.[eeEventID] = 29 AND DATEDIFF(d, PC.[EventDate], GETDATE()) <= 14 THEN DO.[ActionFlag]
				ELSE NULL
			END
FROM  	DataOutICWP01Payroll   DO 
		INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	ADO.[mapJobsID]   			= 	DO.[mapJobsID] 
														AND	ADO.[MapperID] 	 			=	DO.[MapperID] 
														AND ADO.[ProductsID]			=  	DO.[ProductsID] 
														AND	ADO.[Code] 					= 	DO.[Code]
														AND	ADO.[CoverageLevel] 		= 	DO.[CoverageLevel]
														AND	ADO.[Basis] 				= 	DO.[Basis]
														AND	ADO.[CostAnnual] 			= 	DO.[CostAnnual]
														AND	ADO.[CostPerPay] 			= 	DO.[CostPerPay]
														AND	ADO.[EEBasis] 				= 	DO.[EEBasis]
														AND	ADO.[PreCalc] 				= 	DO.[PreCalc]
														AND ADO.[CoverageBeginDate]  	!= 	DO.[CoverageBeginDate] 
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID]				= 	DO.[mapJobsID]
														AND	PC.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	CAST(PROD.[EmployerKey] AS int) IN (1, 2, 5, 6, 8, 13, 19, 20, 30)
WHERE  	DO.[mapJobsID] = @intJobsID 
AND  	DO.[ErrorFlag] IS NULL 
AND  	ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[ProductsID] NOT IN ('14', '16', '18', 'SLF')


UPDATE	DO
SET		[ActionFlag] = 
			CASE
				WHEN PC.[eeEventID] = 29 AND DATEDIFF(d, PC.[EventDate], GETDATE()) <= 14 THEN DO.[ActionFlag]
				ELSE NULL
			END
FROM  	DataOutICWP01Payroll   DO 
		INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	ADO.[mapJobsID]   			= 	DO.[mapJobsID] 
														AND	ADO.[MapperID] 	 			=	DO.[MapperID] 
														AND ADO.[ProductsID]			=  	DO.[ProductsID] 
														AND	ADO.[Code] 					= 	DO.[Code]
														AND	ADO.[CoverageLevel] 		= 	DO.[CoverageLevel]
														AND	ADO.[Basis] 				= 	DO.[Basis]
														AND	ADO.[CostAnnual] 			= 	DO.[CostAnnual]
														AND	ADO.[CostPerPay] 			= 	DO.[CostPerPay]
														AND	ADO.[EEBasis] 				= 	DO.[EEBasis]
														AND	ADO.[PreCalc] 				= 	DO.[PreCalc]
														AND ADO.[CoverageBeginDate]  	!= 	DO.[CoverageBeginDate] 
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID]				= 	DO.[mapJobsID]
														AND	PC.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	CAST(PROD.[EmployerKey] AS int) IN (14, 16, 18)
WHERE  	DO.[mapJobsID] = @intJobsID 
AND  	DO.[ErrorFlag] IS NULL 
AND  	ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[ProductsID] = 'SLF'


/**********************************************************************************************	
		Per td #4675
**********************************************************************************************/
UPDATE	DO
SET		[ActionFlag] = NULL
FROM	DataOutICWP01Payroll AS DO
		INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID] 						= 	DO.[mapJobsID]
														AND	ADO.[MapperID]							=	DO.[MapperID]
														AND ISNULL(ADO.[ProductsID], '') 			= 	ISNULL(DO.[ProductsID], '') 
														AND ISNULL(ADO.[OptionsID], '') 			= 	ISNULL(DO.[OptionsID], '') 
														AND ISNULL(ADO.[EmployeeSSN], '') 			= 	ISNULL(DO.[EmployeeSSN], '') 
														AND ISNULL(ADO.[CoverageBeginDate], '') 	= 	ISNULL(DO.[CoverageBeginDate], '') 
														AND ISNULL(ADO.[CoverageEndDate], '') 		= 	ISNULL(DO.[CoverageEndDate], '') 
														AND ISNULL(ADO.[Code], '') 					= 	ISNULL(DO.[Code], '') 
														AND ISNULL(ADO.[CoverageLevel], '') 		= 	ISNULL(DO.[CoverageLevel], '') 
														AND ISNULL(ADO.[Basis], '') 				= 	ISNULL(DO.[Basis], '') 
														AND ISNULL(ADO.[CostAnnual], '') 			= 	ISNULL(DO.[CostAnnual], '') 
														AND ISNULL(ADO.[CostPerPay], '') 			= 	ISNULL(DO.[CostPerPay], '') 
														AND ISNULL(ADO.[EEBasis], '') 				= 	ISNULL(DO.[EEBasis], '') 
														AND ISNULL(ADO.[PreCalc], '') 				= 	ISNULL(DO.[PreCalc], '') 
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') = 'C'


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
