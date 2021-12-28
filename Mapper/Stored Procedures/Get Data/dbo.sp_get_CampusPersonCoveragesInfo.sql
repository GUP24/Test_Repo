SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPersonCoveragesInfo    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPersonCoveragesInfo]
GO

CREATE procedure [dbo].[sp_get_CampusPersonCoveragesInfo] (
											@intEmployersId int,
			     							@intJobsID int)
			     
/******************************************************************
Purpose :   This will retrieve the Person Coverage Information from Campus 

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   a record set

Authors :	Hung Bui 				09/23/2002		Created
			
			Richard W Collins 		10/04/2005		Modified
			Expanded to include Goal Amount and Volume on Flex Credits processing per TD #250 (BAEDI)
			
			Richard W Collins		09/28/2006		Modified
			Added fields for all APC records for VWB Life 70 records
			
			Richard W Collins		07/14/2008		Modified
			Removed Linked Server info

*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
--exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
--										@intJobsID,
--										@varLSPrefix OUTPUT




SELECT	APC.[PersonsCoverageID], 
			APC.ApprovalDate,
			APC.ApprovedBy,
			APC.AssignmentDate,
			APC.AuditLogonID,
			APC.BillingCode,
			APC.CarrierStartDate,
			APC.CarrierTerminationDate,
			APC.CoverageBeginDate,
			APC.CoverageChangeDate,
			APC.CoverageCostChangeDate,
			APC.CoverageEndDate,
			APC.DataChangeDate,
			APC.eeApprovalFlagID,
			APC.eeCoverageLevelsID,
			APC.eeElectionTypeID,
			APC.eeEventID,
			APC.EmployerKey,
			APC.EmployersID,
			APC.EstPCP1Patient,
			APC.EstPCP2Patient,
			APC.EventDate,
			APC.GoalAmount,
			APC.MonthlyCostPost,
			APC.MonthlyCostPre,
			APC.MonthlyPremium,
			APC.OptionsID,
			APC.PayPeriodCostPost,
			APC.PayPeriodCostPre,
			APC.PCPName1,
			APC.PCPName2,
			APC.PendingFlag,
			APC.PersonsCoverageID,
			APC.PersonsID,
			APC.PriorCoverageMonth,
			APC.ProdOptCovTerminationDate,
			APC.ProductsID,
			APC.ProductStartDate,
			APC.ProofDocument,
			APC.ProofRequiredDate,
			APC.ProofSubmissionDate,
			APC.PseudoSSN,
			APC.Rate,
			APC.RatePer,
			APC.ReasonID,
			APC.ReasonText,
			APC.RejectionReason,
			APC.SaveOrder,
			APC.TaxFlag,
			APC.TerminationAssignmentDate,
			APC.Volume,
			APC.VolumeAge
	FROM 	[AppPersonCoverageCampus] AS APC
			INNER JOIN [PersonsCampus] AS P 
				ON P.PersonsID = APC.PersonsID
			INNER JOIN [camEmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN [camEmployers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = CONVERT(varchar, @intEmployersID)
	AND		EL.LocationFlag = 0
	
	UNION
	
	SELECT	PC.[PersonsCoverageID], 
			NULL AS ApprovalDate,
			NULL AS ApprovedBy,
			PC.AssignmentDate,
			PC.AuditLogonID,
			PC.BillingCode,
			PC.CarrierStartDate,
			PC.CarrierTerminationDate,
			PC.CoverageBeginDate,
			PC.CoverageChangeDate,
			PC.CoverageCostChangeDate,
			PC.CoverageEndDate,
			PC.DataChangeDate,
			NULL as eeApprovalFlagID,
			PC.eeCoverageLevelsID,
			PC.eeElectionTypeID,
			PC.eeEventID,
			PC.EmployerKey,
			PC.EmployersID,
			PC.EstPCP1Patient,
			PC.EstPCP2Patient,
			PC.EventDate,
			PC.GoalAmount,
			PC.MonthlyCostPost,
			PC.MonthlyCostPre,
			PC.MonthlyPremium,
			PC.OptionsID,
			PC.PayPeriodCostPost,
			PC.PayPeriodCostPre,
			PC.PCPName1,
			PC.PCPName2,
			NULL as PendingFlag,
			PC.PersonsCoverageID,
			PC.PersonsID,
			PC.PriorCoverageMonth,
			PC.ProdOptCovTerminationDate,
			PC.ProductsID,
			PC.ProductStartDate,
			'''' as ProofDocument,
			NULL as ProofRequiredDate,
			NULL as ProofSubmissionDate,
			PC.PseudoSSN,
			PC.Rate,
			PC.RatePer,
			PC.ReasonID,
			PC.ReasonText,
			NULL as RejectionReason,
			NULL as SaveOrder,
			PC.TaxFlag,
			PC.TerminationAssignmentDate,
			PC.Volume,
			PC.VolumeAge
	FROM 	[PersonCoverageCampus] AS PC
			INNER JOIN [PersonsCampus] AS P 
				ON P.PersonsID = PC.PersonsID
			INNER JOIN [camEmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN [camEmployers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = CONVERT(varchar, @intEmployersID)
	AND		EL.LocationFlag = 0

/*

SELECT @varSql = 
	'
	SELECT	APC.[PersonsCoverageID], 
			APC.ApprovalDate,
			APC.ApprovedBy,
			APC.AssignmentDate,
			APC.AuditLogonID,
			APC.BillingCode,
			APC.CarrierStartDate,
			APC.CarrierTerminationDate,
			APC.CoverageBeginDate,
			APC.CoverageChangeDate,
			APC.CoverageCostChangeDate,
			APC.CoverageEndDate,
			APC.DataChangeDate,
			APC.eeApprovalFlagID,
			APC.eeCoverageLevelsID,
			APC.eeElectionTypeID,
			APC.eeEventID,
			APC.EmployerKey,
			APC.EmployersID,
			APC.EstPCP1Patient,
			APC.EstPCP2Patient,
			APC.EventDate,
			APC.GoalAmount,
			APC.MonthlyCostPost,
			APC.MonthlyCostPre,
			APC.MonthlyPremium,
			APC.OptionsID,
			APC.PayPeriodCostPost,
			APC.PayPeriodCostPre,
			APC.PCPName1,
			APC.PCPName2,
			APC.PendingFlag,
			APC.PersonsCoverageID,
			APC.PersonsID,
			APC.PriorCoverageMonth,
			APC.ProdOptCovTerminationDate,
			APC.ProductsID,
			APC.ProductStartDate,
			APC.ProofDocument,
			APC.ProofRequiredDate,
			APC.ProofSubmissionDate,
			APC.PseudoSSN,
			APC.Rate,
			APC.RatePer,
			APC.ReasonID,
			APC.ReasonText,
			APC.RejectionReason,
			APC.SaveOrder,
			APC.TaxFlag,
			APC.TerminationAssignmentDate,
			APC.Volume,
			APC.VolumeAge
	FROM 	' + @varLSPrefix + '[AppPersonCoverage] AS APC
			INNER JOIN ' + @varLSPrefix + '[Persons] AS P 
				ON P.PersonsID = APC.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	
	UNION
	
	SELECT	PC.[PersonsCoverageID], 
			NULL AS ApprovalDate,
			NULL AS ApprovedBy,
			PC.AssignmentDate,
			PC.AuditLogonID,
			PC.BillingCode,
			PC.CarrierStartDate,
			PC.CarrierTerminationDate,
			PC.CoverageBeginDate,
			PC.CoverageChangeDate,
			PC.CoverageCostChangeDate,
			PC.CoverageEndDate,
			PC.DataChangeDate,
			NULL as eeApprovalFlagID,
			PC.eeCoverageLevelsID,
			PC.eeElectionTypeID,
			PC.eeEventID,
			PC.EmployerKey,
			PC.EmployersID,
			PC.EstPCP1Patient,
			PC.EstPCP2Patient,
			PC.EventDate,
			PC.GoalAmount,
			PC.MonthlyCostPost,
			PC.MonthlyCostPre,
			PC.MonthlyPremium,
			PC.OptionsID,
			PC.PayPeriodCostPost,
			PC.PayPeriodCostPre,
			PC.PCPName1,
			PC.PCPName2,
			NULL as PendingFlag,
			PC.PersonsCoverageID,
			PC.PersonsID,
			PC.PriorCoverageMonth,
			PC.ProdOptCovTerminationDate,
			PC.ProductsID,
			PC.ProductStartDate,
			'''' as ProofDocument,
			NULL as ProofRequiredDate,
			NULL as ProofSubmissionDate,
			PC.PseudoSSN,
			PC.Rate,
			PC.RatePer,
			PC.ReasonID,
			PC.ReasonText,
			NULL as RejectionReason,
			NULL as SaveOrder,
			PC.TaxFlag,
			PC.TerminationAssignmentDate,
			PC.Volume,
			PC.VolumeAge
	FROM 	' + @varLSPrefix + '[PersonCoverage] AS PC
			INNER JOIN ' + @varLSPrefix + '[Persons] AS P 
				ON P.PersonsID = PC.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 
				ON EL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 
				ON E.EmployersID = EL.EmployersID
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	'
			
			
	EXEC (@varSql)

	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
         		GOTO ERRHANDLER
      		END


ERRHANDLER:

   	IF @intErrNo = 0
	begin		
	     RAISERROR('Cannot retrieve Employee Coverage information from Campus.', 16, 1)
   	end 
*/


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

