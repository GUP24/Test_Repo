SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_D_DependencyProducts    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_DependencyProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [stp_D_DependencyProducts]
GO
Create Procedure dbo.stp_D_DependencyProducts
	@DepProductsID int = Null,
	@PrimaryProductID int,
	@PrimaryOptionsID int = NULL ,
	@EmployersID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/31/2002
	Created By		: Yogesh P
	Description		:  This Procedure deletes a Dependency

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
Declare @DepProductCount int
Declare @TableName varchar(50)
Declare @OptionTableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'DependencyProducts'
					Set @OptionTableName = 'Options'
				END
			Else if @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearDependencyProducts'
					Set @OptionTableName = 'NextYearOptions'
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			Set @cmd= 'Select @DepProductCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
			PrimaryProductID = '+ltrim(@PrimaryProductID)+'  and EmployersID = '+ltrim(@EmployersID)
						
			If @PrimaryOptionsID is NULL and @PrimaryOptionsID  = 0
				Set @cmd = @cmd + 'and PrimaryOptionsID is NULL '
			Else If @PrimaryOptionsID > 0
				Set @cmd = @cmd + ' and PrimaryOptionsID = '+ltrim(@PrimaryOptionsID)
				
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @DepProductCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @DepProductCount Output

			If @DepProductCount <= 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END

			If @DepProductsID is NOT NULL and @PrimaryProductID > 0 and @PrimaryOptionsID is NOT NULL and @PrimaryOptionsID > 0 --Option based sending all values from GUI for remove
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Where DePProductsID = '+ltrim(@DepProductsID)+' and EmployersID = '+ltrim(@EmployersID)
			else
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Where PrimaryProductID = '+ltrim(@PrimaryProductID)+' and PrimaryOptionsID = '+ltrim(@PrimaryOptionsID)+'
				and EmployersID = '+ltrim(@EmployersID)
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			--validate for any other dependency products. If none, then set the Primary option dependencyproductflag to 0
			Set @cmd= 'Select @DepProductCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
			PrimaryProductID = '+ltrim(@PrimaryProductID)+'  and EmployersID = '+ltrim(@EmployersID)
						
			If @PrimaryOptionsID is NULL and @PrimaryOptionsID  = 0
				Set @cmd = @cmd + 'and PrimaryOptionsID is NULL '
			Else If @PrimaryOptionsID > 0
				Set @cmd = @cmd + ' and PrimaryOptionsID = '+ltrim(@PrimaryOptionsID)
				
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @DepProductCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @DepProductCount Output

			If @DepProductCount <= 0
				BEGIN
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set dependencyproductflag = 0 Where OptionsID = '+ltrim(@PrimaryOptionsID)+'
						and EmployersID = '+ltrim(@EmployersID)
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END
				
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
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

 

