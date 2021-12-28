SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusDCoveragesID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusDCoveragesID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusDCoveragesID]
GO

CREATE PROCEDURE [dbo].[sp_update_CampusDCoveragesID]
	@intOldID	int,
	@intNewID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusDependentCoveragesID 
			field in DependentCoverage tables

Inputs  :	@intOldDCoverageID	original Mapper DependentCoveragesID
			@intNewDCoverageID	the new DependentCoveragesID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	08/02/2001	Created
			Hung Bui	06/03/2002	Changed code for 4.0
			Hung Bui	07/18/2002	Changed code for 4.5
			Hung Bui	03/20/2003	Changed code for 5.0
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo	int

BEGIN TRANSACTION Update_CampusDCoveragesID_Trans

-- Update Dependents table
UPDATE	AppDependentCoverage50
SET		CampusDependentCoveragesID = @intNewID,
		ChangeFlag = 'I'
WHERE	DependentCoveragesID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ERRORHANDLER
	END

COMMIT TRANSACTION Update_CampusDCoveragesID_Trans

RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN "Cannot update CampusDependentCoveragesID for AppDependentCoverage50 table."

			ELSE "Unknown error occured."
		END

	ROLLBACK TRANSACTION Update_CampusDCoveragesID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

