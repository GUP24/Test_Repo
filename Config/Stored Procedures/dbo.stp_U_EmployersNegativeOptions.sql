SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersNegativeOptions    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployersNegativeOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployersNegativeOptions]
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersNegativeOptions    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EmployersNegativeOptions
		@EmployersID int,
		@ProductsID int,
		@OptionsID int,
		@NegativeOptionsID int,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		:  This Procedure updates the data in the EmpNegOptions table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

DECLARE	@EmployersID int
DECLARE	@ProductsID int
DECLARE	@OptionsID int
DECLARE	@NegativeOptionsID int
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int

Set @EmployersID = 2
Set @ProductsID = 122
Set @OptionsID = 281
Set @NegativeOptionsID = 268
Set @EmployerKey = "Tested Neg"
Set @AuditLogonID = 3333
Set  @CNFServerInfoID = 1
Set @NYFlag =0


End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersNegativesOptions'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmpNegOptions'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	NegativeOptionsID = '+ltrim(@NegativeOptionsID)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	 EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+' and
			OptionsID = '+ltrim(@OptionsID)
--					print @cmd
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
						
			GOTO CommitandComplete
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
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_EmployersNegativeOptions to configuser
GO
 
