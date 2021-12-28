SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_PersonCoverage    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_PersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_PersonCoverage]
GO

CREATE PROCEDURE [dbo].[sp_populate_PersonCoverage]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInEmployeeCoverage table
			to the PersonCoverage table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	Created		08/16/2001
			Hung Bui	Modified	05/09/2002
									Added code for 4.0
			Hung Bui	Modified	07/17/2002
									Added code for 4.5
			Hung Bui	Modified	03/13/2003
									Added code for 5.0
			Hung Bui	Modified	04/01/2003
									Added code for PersonsLevelCoverage50 table
									
			R.Collins	Modified	08/23/2005	
									Removed TRUNC. and Replaced with DELETE FROM
									
			R. Collins	Modified	02/06/2007	TD #2090 (BAEDI) and ITG #48162
									Updated PersonLevelCoverage to cast Volume as Decimal(18,2)

			R. Collins	Modified	02/08/2007	TD #2090 (BAEDI) and ITG #48162
									Updated PersonLevelCoverage to force joins using LevelFlag matching
									OptionComponent #.  Example OptionComponent1 = Level 1
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)

SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

-- Clean out old data
DELETE FROM AppPersonCoverage50

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END


IF @iDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO AppPersonCoverage50

		SELECT	ec.mapEmployersID AS mapEmployersID,
				ec.mapJobsID AS mapJobsID,
				ec.mapFileLoadLogID AS mapFileLoadLogID,		
				Null AS AppPersonRecordID,
				ec.RecordID AS PersonsCoverageID,
				Null AS CampusPersonsCoverageID,
				e.RecordID AS PersonsID,
				Null AS CampusPersonsID,
				CAST(ec.ProductsID AS int) AS ProductsID,
				CAST(ec.OptionsID AS int) AS OptionsID,
				ce.EmployersID AS EmployersID,
				-- CAST(HasCOB AS tinyint) AS HasCOB,
				CAST(ec.CoverageLevelsID AS int) AS eeCoverageLevelsID,
				ec.CoverageBeginDate AS CoverageBeginDate,
				ec.CoverageChangeDate AS CoverageChangeDate,
				ec.CoverageEndDate AS CoverageEndDate,
				ec.[TerminationAssignmentDate] AS [TerminationAssignmentDate],
				ec.ProductStartDate AS ProductStartDate,
				ec.CarrierStartDate AS CarrierStartDate,
				ec.CarrierTerminationDate AS CarrierTerminationDate,
				ec.ProdOptCovTerminationDate AS ProdOptCovTerminationDate,
				ec.CoverageCostChangeDate AS CoverageCostChangeDate,
				-- COBRABegin AS COBRABegin,
				-- COBRAEnd AS COBRAEnd,
				-- COBRAPaidThru AS COBRAPaidThru,
				ec.PseudoSSN AS PseudoSSN,
				2 AS eeElectionTypeID,						-- HTB Default for now
				35 AS eeEventID,							-- HTB Default for now
				GETDATE() AS EventDate,
				ec.PCPName1 AS PCPName1,
				ec.PCPName2 AS PCPName2,
				ec.[EstPCP1Patient] AS [EstPCP1Patient],
				ec.[EstPCP2Patient] AS [EstPCP2Patient],
				ec.[AssignmentDate] AS [AssignmentDate],
				CAST(ISNULL(ec.GoalAmount, 0) AS float) AS GoalAmount,
				CAST(ISNULL(ec.PayPeriodCost, 0) AS float) AS PayPeriodCostPre,
				CAST(ISNULL(ec.PayPeriodCostPosttax, 0) AS float) AS PayPeriodCostPost,
				CAST(ISNULL(ec.MonthlyCost, 0) AS float) AS MonthlyCostPre,
				CAST(ISNULL(ec.MonthlyCostPosttax, 0) AS float) AS MonthlyCostPost,
				CAST(ISNULL(ec.MonthlyPremium, 0) AS float) AS MonthlyPremium,
				CAST(ISNULL(ec.Volume, 0) AS float) AS Volume,
				ec.EmployerKey AS EmployerKey,
				1 AS eeApprovalFlagID,
				'-99' AS ApprovedBy,
				GETDATE() AS ApprovalDate,
				Null AS RejectionReason,
				Null AS ProofDocument,
				Null AS ProofSubmissionDate,
				Null AS ProofRequiredDate,
				0 AS Rate,
				0 AS [RatePer],
				0 AS PendingFlag,
				Null AS SaveOrder,
				ISNULL(ec.TaxFlag, PROD.TaxBasis) AS TaxFlag,
				ec.[BillingCode] AS [BillingCode],
				Null AS [ReasonID],
				Null AS [ReasonText],
				ec.[PriorMonthCoverage] AS [PriorCoverageMonth],
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInEmployees AS e 
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS varchar)
				INNER JOIN BAFFInEmployeeCoverage AS ec 
					ON ec.SSN = e.SSN
				INNER JOIN camProducts AS PROD
					ON PROD.EmployersID = ce.EmployersID
					AND PROD.ProductsID = ec.ProductsID

		WHERE	e.mapEmployersID = @iEmpID
		AND		e.mapJobsID = @iJobID
		AND		(e.ErrorFlag IS NULL)
		AND		(ec.ErrorFlag IS NULL)


		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END
			
			
		--TD #2090
		-- FOR OptionComponents 1-9, changed to cast as decimal 18,2


		--Purge the data for the load
		DELETE FROM PersonsLevelCoverage50

		
		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent1
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent1]
							AND OL.[LevelFlag]  = 1
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent2
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent2]
							AND OL.[LevelFlag]  = 2
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 4

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent3
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent3]
							AND OL.[LevelFlag]  = 3
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 5

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent4
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent4]
							AND OL.[LevelFlag]  = 4
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 6

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent5
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent5]
							AND OL.[LevelFlag]  = 5
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 7

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent6
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent6]
							AND OL.[LevelFlag]  = 6
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 8

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent7
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent7]
							AND OL.[LevelFlag]  = 7
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 9

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent8
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent8]
							AND OL.[LevelFlag]  = 8
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 10

				GOTO ERRORHANDLER
			END


		/************************************************************
		--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent9
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[EmployerKey] = EC.[OptionComponent9]
							AND OL.[LevelFlag]  = 9
							AND OL.[VolumeFlag] != 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)
				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 11

				GOTO ERRORHANDLER
			END
			
		/************************************************************
			--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent1 - Volume
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 
						ec.[mapEmployersID],                                               	-- [mapEmployersID]
						ec.[mapJobsID],                                                    	-- [mapJobsID]
						ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
						ec.[RecordID],                                            			-- [PersonsCoverageID]
						Null,                                      							-- [CampusPersonsCoverageID]
						ce.[EmployersID],                                                  	-- [EmployersID]
						e.[RecordID],                                                    	-- [PersonsID]
						Null,                                              					-- [CampusPersonsID]
						OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
						OL.[LevelFlag],                                                    	-- [LevelFlag]
						[LevelAmount] = 
							CASE
								WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
								ELSE 0.00
							END,                                                  			-- [LevelAmount]
						Null,                                                  				-- [EmployerKey]
						GETDATE(),                                               			-- [DataChangeDate]
						@iAudiltID,                                                 		-- [AuditLogonID]
						Null                                                   				-- [ChangeFlag]
				FROM	BAFFInEmployees AS e 
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
						INNER JOIN BAFFInEmployeeCoverage AS ec 
							ON ec.[SSN] = e.[SSN]
						INNER JOIN camProducts PROD
							ON PROD.[ProductsID] = ec.[ProductsID]
						INNER JOIN camOptions OPT
							ON OPT.[ProductsID]	= ec.[ProductsID]
							AND OPT.[OptionsID] = ec.[OptionsID]	
							AND OPT.[OptOutFlag] = 0							
						INNER JOIN camOptionsLevels AS OL
							ON OL.[ProductsID] = ec.[ProductsID]
							AND OL.[LevelFlag]  = 1
							AND OL.[VolumeFlag] = 1
				WHERE	e.mapEmployersID = @iEmpID
				AND		e.mapJobsID = @iJobID
				AND		(e.ErrorFlag IS NULL)
				AND		(ec.ErrorFlag IS NULL)

				)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END
		
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent2 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0								
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 2
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
					
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent3 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0								
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 3
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END

			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent4 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 4
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent5 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 5
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent6 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 6
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent7 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 7
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent8 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 8
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END
					
			
			/************************************************************
				--Insert the PERSON Data into  -- PersonsLevelCoverage50 -- OptionComponent9 - Volume
			************************************************************/
			INSERT	INTO PersonsLevelCoverage50(
					[mapEmployersID],
					[mapJobsID],
					[mapFileLoadLogID],
					[PersonsCoverageID],
					[CampusPersonsCoverageID],
					[EmployersID],
					[PersonsID],
					[CampusPersonsID],
					[OptionsLevelsID],
					[LevelFlag],
					[LevelAmount],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID],
					[ChangeFlag]
					)
					(
					SELECT 
							ec.[mapEmployersID],                                               	-- [mapEmployersID]
							ec.[mapJobsID],                                                    	-- [mapJobsID]
							ec.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
							ec.[RecordID],                                            			-- [PersonsCoverageID]
							Null,                                      							-- [CampusPersonsCoverageID]
							ce.[EmployersID],                                                  	-- [EmployersID]
							e.[RecordID],                                                    	-- [PersonsID]
							Null,                                              					-- [CampusPersonsID]
							OL.[OptionsLevelsID],                                              	-- [OptionsLevelsID]
							OL.[LevelFlag],                                                    	-- [LevelFlag]
							[LevelAmount] = 
								CASE
									WHEN OL.[VolumeFlag] = 1 THEN Cast(ec.[Volume] as decimal(18,2))
									ELSE 0.00
								END,                                                  			-- [LevelAmount]
							Null,                                                  				-- [EmployerKey]
							GETDATE(),                                               			-- [DataChangeDate]
							@iAudiltID,                                                 		-- [AuditLogonID]
							Null                                                   				-- [ChangeFlag]
					FROM	BAFFInEmployees AS e 
							INNER JOIN camEmployers AS ce 
								ON ce.[EmployerKey] = CAST(e.mapEmployersID AS varchar)
							INNER JOIN BAFFInEmployeeCoverage AS ec 
								ON ec.[SSN] = e.[SSN]
							INNER JOIN camProducts PROD
								ON PROD.[ProductsID] = ec.[ProductsID]
							INNER JOIN camOptions OPT
								ON OPT.[ProductsID]	= ec.[ProductsID]
								AND OPT.[OptionsID] = ec.[OptionsID]	
								AND OPT.[OptOutFlag] = 0																
							INNER JOIN camOptionsLevels AS OL
								ON OL.[ProductsID] = ec.[ProductsID]
								AND OL.[LevelFlag]  = 9
								AND OL.[VolumeFlag] = 1
					WHERE	e.mapEmployersID = @iEmpID
					AND		e.mapJobsID = @iJobID
					AND		(e.ErrorFlag IS NULL)
					AND		(ec.ErrorFlag IS NULL)

					)
		
				IF @@ERROR != 0
					BEGIN
						SET @iErrNo = 4
		
						GOTO ERRORHANDLER
					END					
	END
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE AppPersonCoverage50 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into AppPersonCoverage50 table.'
			
			WHEN 3 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent1.'
			
			WHEN 4 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent2.'
			
			WHEN 5 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent3.'
			
			WHEN 6 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent4.'
			
			WHEN 7 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent5.'
			
			WHEN 8 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent6.'
			
			WHEN 9 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent7.'
			
			WHEN 10 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent8.'
			
			WHEN 11 THEN 'Cannot INSERT records into PersonsLevelCoverage50 table, OptionComponent9.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

