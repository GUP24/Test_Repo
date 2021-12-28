SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_CNFGroups]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_CNFGroups]
GO
Create Procedure stp_D_CNFGroups
	@CNFGroupID int,
	@ReturnCode int Output 

WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @CampDBName varchar(50)
Declare @ClientCount int
Declare @UserCount int
Declare @CampusGroupCount int
Set @ReturnCode = 1
BEGIN

	Select @ClientCount = Count(*) from CNF_ClientGroups WHere CNFGroupID = ltrim(@CNFGroupID)
	
	If @ClientCount > 0
		BEGIN
			Set @ReturnCode = 2
			GOTO ReturnResult
		END
	Select @UserCount = count(*) from CNF_Logon Where CNFGroupID = ltrim(@CNFGroupID)

	If @ClientCount > 0
		BEGIN
			Set @ReturnCode = 3
			GOTO ReturnResult
		END
	
	Set @cmd1 = N''+' Select @CampusGroupCount = count(*) from '+ltrim(@CampDBName)+'.dbo.GroupEmployer Where ConfigID = '+convert(varchar(50),ltrim(@CNFGroupID))+''
	Set @paramdef = N' @CampusGroupCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@CampusGroupCount Output
	
	If @CampusGroupCount > 0
		BEGIN
			Set @ReturnCode = 4
			GOTO ReturnResult
		END
	
	Delete from CNF_Groups Where CNFGroupID = ltrim(@CNFGroupID)
		
	Set @ReturnCode = 0
ReturnResult:
END
