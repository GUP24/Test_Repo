SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CampusStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CampusStatus]
GO
Create Procedure stp_S_CampusStatus
	@CNFServerInfoID int,
	@ReturnCode  int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/23/2002
	Created By			: Yogesh P
	Description				: This Procedure indicates whether the configuration is on for Colonial Product.		

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd1 = N''+' Select  @ReturnCode = CampusConfigFlag from '+ltrim(@CampDBName)+'.dbo.eeCampusConfig '
	Set @paramdef = N' @ReturnCode int Output '
	Exec sp_executesql @cmd1,@paramdef,@ReturnCode Output
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

