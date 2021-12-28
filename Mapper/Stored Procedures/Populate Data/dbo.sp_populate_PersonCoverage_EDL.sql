SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_PersonCoverage_EDL    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_PersonCoverage_EDL]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_PersonCoverage_EDL]
GO

CREATE PROCEDURE [dbo].[sp_populate_PersonCoverage_EDL]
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
			Thuy Bui	Modified	10/08/2003
									Modified code to load NISD H02 Cancer & Critical Illness Products
			R.Collins	Modified	08/23/2005	
									Removed TRUNC. and Replaced with DELETE FROM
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
				ec.RecordID AS PersonsID,
				P.[PersonsID] AS CampusPersonsID,
				CAST(ec.ProductsID AS int) AS ProductsID,
				CAST(ec.OptionsID AS int) AS OptionsID,
				ce.EmployersID AS EmployersID,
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
				ec.PseudoSSN AS PseudoSSN,
				2 AS eeElectionTypeID,						-- Mapper
				35 AS eeEventID,							-- Mapper Load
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
				'-99' AS ApprovedBy,						-- Mapper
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

		FROM	BAFFInEmployeeCoverage AS ec 
				INNER JOIN PersonsCampus AS P	ON P.[SSN] = ec.[SSN]
				INNER JOIN camEmployers AS CE	ON CE.[EmployerKey] = CAST(P.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD	ON PROD.[ProductsID] = EC.[ProductsID]

		WHERE	ec.[mapJobsID] = @iJobID
		AND		(ec.ErrorFlag IS NULL)


		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END

	END
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE AppPersonCoverage50 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into AppPersonCoverage50 table.'

			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

