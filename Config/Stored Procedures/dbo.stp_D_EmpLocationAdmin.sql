SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_D_EmpLocationAdmin    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_EmpLocationAdmin]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmpLocationAdmin]
GO
/****** Object:  Stored Procedure dbo.stp_D_EmpLocationAdmin    Script Date: 05/01/2002 3:05:48 PM ******/
Create Procedure stp_D_EmpLocationAdmin
	@AdministrationID int,
	@CNFServerInfoID int,	
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 03/05/2002
	Created By		: Yogesh P
	Description		: This stored procedure removes a particular location for an Administrator

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @RowCount int

Set @ReturnCode = 0
BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	Set @cmd1 = N''+' Select @RowCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where AdministrationID = '+ltrim(@AdministrationID)
	Set @paramdef = N' @RowCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@RowCount Output

	If @RowCount > 0
			BEGIN
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin 	where AdministrationID = '+ltrim(@AdministrationID)
				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0 
					Set @ReturnCode = 1
				If (@cmd is Null) OR (@cmd = "")
					Set @ReturnCode = 1
			END
	Else
		@ReturnCode = -1
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

