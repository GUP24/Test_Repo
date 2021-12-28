SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_DependencyProducts    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_DependencyProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_DependencyProducts]
GO
/****** Object:  Stored Procedure dbo.stp_U_DependencyProducts    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_DependencyProducts
		@DePProductsID int = Null,
		@EmployersID int,
		@PrimaryProductID int  = Null,
		@DependencyProductID int = Null,
		@PrimaryOptionsID int = Null,
		@DependencyOptionsID int = Null,
		@DependencyPercentage int = 0,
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
	Description		:  This Procedure updates the exisitng DependencyProducts Definition

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerKey = "CNFGCL"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @OptionsTableName varchar(50)
Declare @DependencyProductFlag int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'DependencyProducts'
					Set @OptionsTableName = 'Options'
				END
			Else if @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearDependencyProducts'
					Set @OptionsTableName = 'NextYearOptions'
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			-- On Hold as certain conditions need to be eveluated for Volume type Dependency
			-- This Code checks for Volume based dependency and in case it is present it resets the Primary and Dependency OptionsID
			If @PrimaryOptionsID is NOT NULL OR @PrimaryOptionsID > 0
				BEGIN
					Set @cmd1 = N''+' Select @DependencyProductFlag = DependencyProductFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' Where OptionsID = '+ltrim(@PrimaryOptionsID)
					Set @paramdef = N' @DependencyProductFlag tinyint Output '
					Exec sp_executesql @cmd1,@paramdef, @DependencyProductFlag Output

					If @DependencyProductFlag = 3
						BEGIN
							Set @PrimaryOptionsID = NULL
							Set @DependencyOptionsID = NULL
						END
				END
			Else
				BEGIN
					Set @cmd1 = N''+' Select @DependencyProductFlag = count(*)  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' Where 
					ProductsID = '+ltrim(@PrimaryProductID)+' and DependencyProductFlag = 3 '
					Set @paramdef = N' @DependencyProductFlag tinyint Output '
					Exec sp_executesql @cmd1,@paramdef, @DependencyProductFlag Output

					If @DependencyProductFlag > 0
						BEGIN
							Set @PrimaryOptionsID = NULL
							Set @DependencyOptionsID = NULL
						END
				END				

			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	PrimaryProductID = '+isnull(str(ltrim(@PrimaryProductID)),@Str1)+',PrimaryOptionsID = '+isnull(str(ltrim(@PrimaryOptionsID)),@Str1)+',
			DependencyProductID = '+isnull(str(ltrim(@DependencyProductID)),@Str1)+',DependencyOptionsID = '+isnull(str(ltrim(@DependencyOptionsID)),@Str1)+',
			DependencyPercentage = '+isnull(str(ltrim(@DependencyPercentage)),0)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	DepProductsID  = '+ltrim(@DePProductsID)+' and EmployersID = '+ltrim(@EmployersID)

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
Grant Execute on stp_U_DependencyProducts to configuser
GO
 

