SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_PersonProductEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_PersonProductEligibility]
GO

Create Procedure dbo.stp_D_PersonProductEligibility
	@PersonsID int = 0,
	@RetVal int = 0 Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 7/15/2004
	Created By		: yogesh
	Description		: stored procedure to delete any person eligibility records

	Modification Date	: 8/6/2004
	Modified By		: yogesh
	Description		: added logic to delete all records from the table if there is no personsid supplied, 
						this will be use in the nightly job that will run.
**/

/** Test Variable Definition
End Test Variable Definition **/

Set @RetVal = 0
BEGIN
	SET NOCOUNT ON
	if @PersonsID is NULL OR @PersonsID <= 0
		Delete from PersonProductEligibility
	Else
		Delete from PersonProductEligibility where PersonsID = @PersonsID	
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
