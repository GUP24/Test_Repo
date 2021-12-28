IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_U_DependentVerificationFlag]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_U_DependentVerificationFlag]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_U_DependentVerificationFlag
	@DependentsID int,
	@VerificationFlag tinyint,
	@AuditLogonID int

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_U_DependentVerificationFlag
	-- Purpose	: Updates the dependents verification flag and deletes the dependent coverages if the dependent is rejected
	-- Created By	: Carlis Knight
	-- Created On	: 1/29/2008

-- Modifications	:
Date			Name			Description

**********************************************************************************************************************************************/
SET NOCOUNT ON

UPDATE	Dependents
SET 	VerificationFlag = @VerificationFlag,
		VerificationChangeDate = getdate(),
		AuditLogonID = @AuditLogonID
WHERE 	DependentsID = @DependentsID

If @VerificationFlag = 2
	BEGIN
		UPDATE AppDependentCoverage SET ReasonText = 'Rejected Dependent', AuditLogonID = @AuditLogonID WHERE DependentsID = @DependentsID
		UPDATE DependentCoverage SET ReasonText = 'Rejected Dependent', AuditLogonID = @AuditLogonID WHERE DependentsID = @DependentsID
		UPDATE NextYearDependentCoverage SET ReasonText = 'Rejected Dependent', AuditLogonID = @AuditLogonID WHERE DependentsID = @DependentsID

		DELETE AppDependentCoverage WHERE DependentsID = @DependentsID
		DELETE DependentCoverage WHERE DependentsID = @DependentsID
		DELETE NextYearDependentCoverage WHERE DependentsID = @DependentsID
	END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

