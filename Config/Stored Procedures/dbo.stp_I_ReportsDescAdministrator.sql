SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportsDescAdministrator    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_ReportsDescAdministrator]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_ReportsDescAdministrator]
GO
/****** Object:  Stored Procedure dbo.stp_I_ReportsDescAdministrator    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_ReportsDescAdministrator
	@AdministrationID int,
	@ReportsID int,
	@EmployersID int,	
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure Inserts a record in the Campus Database

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE 	@AdministrationID int
DECLARE	@ReportsID int
DECLARE	@EmployersID int
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 

Set @AdministrationID = 209
Set @ReportsID = 42
Set @EmployersID = 25
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
End Test Variable Definition **/
Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @AdminRowCount int
Declare @GroupEmployerFlag tinyint
Set @Str1 = 'Null'
Set @ReturnCode = 1

Declare @GroupEmployerID int

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @GroupEmployerID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Administration Where AdministrationID = '+ltrim(@AdministrationID)+''
			Set @paramdef = N' @GroupEmployerID int Output '
			Exec sp_executesql @cmd1,@paramdef,@GroupEmployerID Output

--			Select @GroupEmployerID						
			Set @cmd = ' Select @AdminRowCount = count(*) 
						from '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator 
					Where ReportsID = '+ltrim(@ReportsID)+' and
					AdministrationID = '+ltrim(@AdministrationID)+' and GroupEmployerID = '+ltrim(@GroupEmployerID)+'
					and EmployersID = Case (Select GroupEmployerFlag from '+ltrim(@CampDBName)+'.dbo.Reports Where ReportsID = '+ltrim(@ReportsID)+' )
								When 1 then 0 Else '+ltrim(@EmployersID)+' End '
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @AdminRowCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @AdminRowCount Output
	--		Select @GroupEmployerID
			Set @cmd1 = N''+' Select @GroupEmployerFlag = GroupEmployerFlag from '+ltrim(@CampDBName)+'.dbo.Reports WHere ReportsID = '+ltrim(@ReportsID)+''
			Set @paramdef = N' @GroupEmployerFlag tinyint Output '
			Exec sp_executesql @cmd1,@paramdef,@GroupEmployerFlag Output
--			Select @GroupEmployerFlag

			If @AdminRowCount = 0
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator
								(AdministrationID,ReportsID,
								GroupEmployerID,EmployersID,AuditLogonID)
								Values('+ltrim(@AdministrationID)+','+ltrim(@ReportsID)+',
								'+ltrim(@GroupEmployerID)+', Case '+ltrim(@GroupEmployerFlag)+' 
								When 1 then 0 Else '+ltrim(@EmployersID)+' End ,
								'+ltrim(@AuditLogonID)+' )'
--					print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				
					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult
	CommitandComplete:
		Set @ReturnCode = 0
	ReturnResult:
--Select  @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

