SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_ClassesOptions    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_ClassesOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_ClassesOptions]
GO


/****** Object:  Stored Procedure dbo.stp_I_ClassesOptions    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_ClassesOptions
	@eeClassID int,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/1/2002
	Created By		: Yogesh P
	Description		: This Procedure Inserts data in the ClassesOptions table in Campus

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int


Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @ClassesOptionsCount int
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			if @NYFlag = 0
				Set @TableName = 'ClassesOptions'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearClassesOptions'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+'Select @ClassesOptionsCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
						eeClassID = '+ltrim(@eeClassID)+' and ProductsID ='+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
			Set @paramdef = N' @ClassesOptionsCount int Output ' 
			Exec sp_executesql @cmd1,@paramdef,@ClassesOptionsCount Output

			If @ClassesOptionsCount  > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
					(eeClassID,EmployersID,ProductsID,	OptionsID,EmployerKey,AuditLogonID)
					Values	('+ltrim(@eeClassID)+','+ltrim(@EmployersID)+','+ltrim(@ProductsID)+','+ltrim(@OptionsID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+')'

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

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	GOTO ReturnResult
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_ClassesOptions to configuser
GO
 

