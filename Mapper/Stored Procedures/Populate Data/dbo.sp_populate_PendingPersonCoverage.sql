SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_PendingPersonCoverage    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_PendingPersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_PendingPersonCoverage]
GO


CREATE PROCEDURE [dbo].[sp_populate_PendingPersonCoverage]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInPendingEmployeeCoverage table
			to the PendingPersonCoverage table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	01/03/2002
			Hung Bui	05/09/2002	Added code for 4.0
			Hung Bui	07/17/2002	Clean up code for 4.5
			Hung Bui	03/13/2003	Clean up code for 5.0
			Thuy Bui	09/17/2003	Cast PriorMonthCoverage to int, otherwise it caused error\
			R.Collins	08/23/2005	Removed TRUNC. and Replaced with DELETE FROM
			Thuy Bui	03/15/2006	Added a join to BAFFInEmployeeCoverage to use its ec.RecordID AS PersonsCoverageID
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)

SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

-- Clean out old data
DELETE FROM PendingPersCoverage50

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END


IF @iDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO PendingPersCoverage50

		SELECT	pec.mapEmployersID AS mapEmployersID,
				pec.mapJobsID AS mapJobsID,
				pec.mapFileLoadLogID AS mapFileLoadLogID,		
				pec.RecordID AS PendingPersRecordID,
				ec.RecordID AS PersonsCoverageID,
				Null AS CampusPersonsCoverageID,
				e.RecordID AS PersonsID,
				Null AS CampusPersonsID,
				CAST(pec.ProductsID AS int) AS ProductsID,
				CAST(pec.OptionsID AS int) AS OptionsID,
				ce.EmployersID AS EmployersID,
				CAST(pec.CoverageLevelsID AS int) AS eeCoverageLevelsID,
				pec.CoverageBeginDate AS CoverageBeginDate,
				pec.CoverageChangeDate AS CoverageChangeDate,
				pec.CoverageEndDate AS CoverageEndDate,
				pec.[TerminationAssignmentDate] AS [TerminationAssignmentDate],
				pec.ProductStartDate AS ProductStartDate,
				pec.CarrierStartDate AS CarrierStartDate,
				pec.CarrierTerminationDate AS CarrierTerminationDate,
				pec.ProdOptCovTerminationDate AS ProdOptCovTerminationDate,
				pec.CoverageCostChangeDate AS CoverageCostChangeDate,
				pec.PseudoSSN AS PseudoSSN,
				2 AS eeElectionTypeID,				-- HTB Default for now
				35 AS eeEventID,					-- HTB Default for now
				GETDATE() AS EventDate,
				pec.PCPName1 AS PCPName1,
				pec.PCPName2 AS PCPName2,
				pec.[EstPCP1Patient] AS [EstPCP1Patient],
				pec.[EstPCP2Patient] AS [EstPCP2Patient],
				pec.[AssignmentDate] AS [AssignmentDate],
				CAST(ISNULL(pec.PayPeriodCost, 0) AS float) AS PayPeriodCostPre,
				CAST(ISNULL(pec.PayPeriodCostPostTax, 0) AS float) AS PayPeriodCostPost,
				CAST(ISNULL(pec.GoalAmount, 0) AS float) AS GoalAmount,
				CAST(ISNULL(pec.MonthlyCost, 0) AS float) AS MonthlyCostPre,
				CAST(ISNULL(pec.MonthlyCostPostTax, 0) AS float) AS MonthlyCostPost,
				CAST(ISNULL(pec.MonthlyPremium, 0) AS float) AS MonthlyPremium,
				CAST(ISNULL(pec.Volume, 0) AS float) AS Volume,
				pec.EmployerKey AS EmployerKey,
				2 AS eeApprovalFlagID,				-- Pending
				Null AS ApprovedBy,
				Null AS ApprovalDate,
				Null AS RejectionReason,
				'Evidence of Insurability' AS ProofDocument,
				Null AS ProofSubmissionDate,
				Null AS ProofRequiredDate,
				0 AS Rate,
				0 AS [RatePer],
				1 AS ProcessFlag,
				ISNULL(pec.TaxFlag, PROD.TaxBasis) AS TaxFlag,
				pec.[BillingCode] AS [BillingCode],
				Null AS [ReasonID],
				Null AS [ReasonText],
				Null AS AppPersonRecordID,
				ISNULL(pec.ConfirmationFlag, 0) AS ConfirmationFlag,
				pec.ConfirmationDateTime AS ConfirmationDateTime,
				CAST(pec.[PriorMonthCoverage] AS int) AS [PriorCoverageMonth],
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag
		FROM	BAFFInEmployees AS e 
				INNER JOIN camEmployers AS ce 					ON 	ce.EmployerKey 		= 	CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN BAFFInPendingEmployeeCoverage AS pec ON 	pec.mapJobsID		=	e.mapJobsID
																AND	pec.SSN 			= 	e.SSN
																AND	pec.ErrorFlag 		IS	NULL
				INNER JOIN camProducts AS PROD					ON 	PROD.EmployersID 	= 	ce.EmployersID
																AND PROD.ProductsID 	= 	pec.ProductsID
				INNER JOIN BAFFInEmployeeCoverage AS ec 		ON 	ec.mapJobsID		=	e.mapJobsID
																AND	ec.SSN 				= 	e.SSN
																AND	ec.ErrorFlag 		IS	NULL
																AND	ec.ProductsID		=	pec.ProductsID
		WHERE	e.mapJobsID = @iJobID
		AND		e.ErrorFlag IS NULL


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
			WHEN 1 THEN 'Cannot TRUNCATE records from PendingPersonCoverage50 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into PendingPersonCoverage50 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

