SET QUOTED_IDENTIFIER OFF 
SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_DeleteDependent]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_DeleteDependent]
GO
CREATE PROCEDURE [dbo].[stp_DeleteDependent]
(
	@intDependentsID	int,
	@intDelDep		BIT    OUTPUT  	-- 0 = Save Successfull
						-- 1 = Save Fail
)
/******************************************************************************************
PROCEDURE NAME:	stp_DeleteDependent
AUTHOR:		Pradeep Kumar
DATE CREATED:	12/09/2002
DESCRIPTION:	Delete dependents data from Dependent and Additional Dep data table
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/

WITH ENCRYPTION
AS


SET NOCOUNT ON
SET XACT_ABORT ON

BEGIN TRANSACTION

Declare @intCode int

Delete from DependentsAdditionalInfo where DependentsID = @intDependentsID

SELECT @intCode = @@ERROR
if @intCode > 0
	Begin
	SELECT @intDelDep = 1
	ROLLBACK TRANSACTION
	End
else
	Begin
	Delete from RejectedAppDependentCoverage  where DependentsID = @intDependentsID
	End
SELECT @intCode = @@ERROR
if @intCode > 0
	Begin
	SELECT @intDelDep = 1
	ROLLBACK TRANSACTION
	End
else
	Begin
	Delete from Dependents where DependentsID = @intDependentsID
	End
SELECT @intCode = @@ERROR

if @intCode > 0
	Begin
	SELECT @intDelDep = 1
	ROLLBACK TRANSACTION
	End
else
	Begin
	SELECT @intDelDep = 0
	COMMIT TRANSACTION
	End

SET XACT_ABORT OFF
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_DeleteDependent]  TO [eeCampus]
GO