IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_M_PremiumPersonCoverage]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_M_PremiumPersonCoverage]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_M_PremiumPersonCoverage
	@PersonsID int,
	@ProductsID int,
	@PaidThroughDate smalldatetime,
	@CoverageBeginDate smalldatetime = NULL,
	@AuditLogonID int,
	@RowCount int output
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_M_PremiumPersonCoverage
	-- Purpose	: Used by Allocation Engine to Update PersonCoverage PaidThroughDate or AppPersonCoverage
				PaidThroughDate and Coverage dates
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/18/2005

	-- Modifications:
	
	Date			Name			Description
	4/18/2005		Carlis Knight		Don't advance paid through date if promoting opt out apc record
**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int,@ProductsID int,@PaidThroughDate smalldatetime,@CoverageBeginDate smalldatetime,@AuditLogonID int
--Select @PersonsID = 1, @ProductsID = 1, @PaidThroughDate = '2/28/2005',@CoverageBeginDate = '2/1/2005',@AuditLogonID = -2
--End Test Code

--Begin Variable Declaration
Declare @intAppPersonRecordID int, @dtProductStartDate smalldatetime, @dtCarrierStartDate smalldatetime,
	@dtOldPaidThroughDate smalldatetime, @intOptOutFlag int, @intFutureEffective int
--End Variable Declaration
BEGIN
	SET NOCOUNT ON

	If @CoverageBeginDate IS NULL
		UPDATE 	PersonCoverage
		SET 	PaidThroughDate = @PaidThroughDate, AuditLogonID = @AuditLogonID
		WHERE 	PersonsID = @PersonsID AND ProductsID = @ProductsID
	Else 
		BEGIN
			SELECT 	@intAppPersonRecordID = apc.AppPersonRecordID,
				@dtProductStartDate = apc.ProductStartDate,
				@dtCarrierStartDate = apc.CarrierStartDate,
				@dtOldPaidThroughDate = pc.PaidThroughDate,
				@intOptOutFlag = o.OptOutFlag
			FROM	AppPersonCoverage apc
				INNER JOIN Options o ON apc.OptionsID = o.OptionsID
				LEFT OUTER JOIN PersonCoverage pc ON apc.PersonsCoverageID = pc.PersonsCoverageID
			WHERE	apc.PersonsID = @PersonsID 
				AND apc.ProductsID = @ProductsID 
				AND apc.eeApprovalFlagID = 3

			If @dtProductStartDate > @CoverageBeginDate 
				Set @dtProductStartDate = @CoverageBeginDate

			If @dtCarrierStartDate > @CoverageBeginDate 
				Set @dtCarrierStartDate = @CoverageBeginDate

			If @CoverageBeginDate > getdate()
				SET @intFutureEffective = 1
			Else
				SET @intFutureEffective = 0

			UPDATE 	AppPersonCoverage
			SET 	CoverageBeginDate = @CoverageBeginDate,
				CoverageChangeDate = @CoverageBeginDate,
				ProductStartDate = @dtProductStartDate,
				CarrierStartDate = @dtCarrierStartDate,
				CoverageCostChangeDate = @CoverageBeginDate,
				eeApprovalFlagID = CASE @intFutureEffective WHEN 0 THEN 1 ELSE eeApprovalFlagID END,
				ApprovedBy = @AuditLogonID,
				ApprovalDate = getdate(),
				PaidThroughDate = CASE @intOptOutFlag WHEN 0 THEN @PaidThroughDate ELSE @dtOldPaidThroughDate END,
				AuditLogonID = @AuditLogonID
			WHERE 	AppPersonRecordID = @intAppPersonRecordID
		END

	SET @RowCount = @@RowCount

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
