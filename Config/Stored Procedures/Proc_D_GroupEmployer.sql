SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_GroupEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_GroupEmployer]
GO

Create Procedure stp_D_GroupEmployer
	@GroupEmployerID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/17/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes the group created in Campus

	Modification Date	:
	Modified By		:
	Description		:
**/
/** ReturnCode
	0 -- Success
	1 -- Failure
	2 -- Employer Association
	3 -- Administration Association
	4 -- Feature Association
**/
/** Test Variable Definition
Declare	@GroupEmployerID int
Declare	@CNFServerInfoID int
Declare	@ReturnCode int 

Set @GroupEmployerID = 8
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @RowCount int

Declare @cmd1 nvarchar(500)
Declare @paramdef  nvarchar(100)

Set @ReturnCode = -1
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+'Select @RowCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = '+ltrim(@GroupEmployerID)
	Set @paramdef = N' @RowCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@RowCount Output

--	Select @RowCount
	If @RowCount > =  1
		BEGIN
			Set @ReturnCode = 3
			GOTO ReturnResult
		END
	Else If @RowCount = 0
		BEGIN
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.GroupEmployer Where GroupEmployerID = '+ltrim(@GroupEmployerID)
			Exec (@cmd)
			If @@Error <> 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If @cmd = "" OR @cmd is NULL
				GOTO RollbackTransaction

			GOTO CommitandComplete
		END
	Else
		GOTO ReturnResult

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0

	ReturnResult:
--Select @ReturnCode
END	


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
