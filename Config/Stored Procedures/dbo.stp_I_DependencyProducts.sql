SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_DependencyProducts    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DependencyProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DependencyProducts]
GO


/****** Object:  Stored Procedure dbo.stp_I_DependencyProducts    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure dbo.stp_I_DependencyProducts
	@DePProductsID int = Null,
	@EmployersID int,
	@PrimaryProductID int  = Null,
	@DependencyProductID int = Null,
	@PrimaryOptionsID int = Null,
	@DependencyOptionsID int = Null,
	@DependencyPercentage int = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/1/2002
	Created By		: Yogesh P
	Description		:  This Procedure inserts Record in the DependencyProducts table

	Modification Date	: 1/10/2003
	Modified By		: Yogesh 
	Description		: In case the Option is an OptOut option then it need not have a Dependency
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
Declare @TableName varchar(50)
Declare @DepProductCount int
Declare @NewDepProductsID int
Declare @OptionsTableName varchar(50)
Declare @OptOutFlag tinyint

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'DependencyProducts'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearDependencyProducts'
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END

			If @PrimaryOptionsID is NOT NULL and @PrimaryOptionsID > 0
				BEGIN
					Set @cmd1 = N''+' Select @OptOutFlag  = OptOutFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+'
					Where OptionsID = '+ltrim(@PrimaryOptionsID)
					Set @paramdef = N' @OptOutFlag tinyint Output '
					Exec sp_executesql @cmd1,@paramdef,@OptOutFlag Output
					
					If @OptOutFlag = 1
						BEGIN
							Set @ReturnCode = 3
							Set @NewID = 0
							GOTO ReturnResult
						END
				END
				
				Set @cmd1 = N''+'Select @DepProductCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
							PrimaryProductID = '+ltrim(@PrimaryProductID)+' and PrimaryOptionsID = '+isnull(str(ltrim(@PrimaryOptionsID)),@Str1)+' 
							and DependencyOptionsID = '+isnull(str(ltrim(@DependencyOptionsID)),@Str1)+' and EmployersID = '+ltrim(@EmployersID)
				Set @paramdef = N' @DepProductCount int Output '
				Exec sp_executesql @cmd1, @paramdef, @DepProductCount Output

				If @DepProductCount is null
					Set @DepProductCount = 0
					
				If @DepProductCount > 0
					BEGIN
						Set @ReturnCode = 2
						Set @NewID = 0
						GOTO ReturnResult
					END

					Set @cmd1 = N''+' select @NewDepProductsID = max(MaxID) from (select isnull(max(DepProductsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.DependencyProducts
							union select isnull(max(DepProductsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearDependencyProducts) As MaxIDs'
					Set @paramdef = N' @NewDepProductsID int Output '
					Exec sp_executesql @cmd1,@paramdef,@NewDepProductsID Output

					If @NewDepProductsID is null
						Set @NewDepProductsID  = 1
					
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
					(DepProductsID,EmployersID,PrimaryProductID,DependencyProductID,
					PrimaryOptionsID,DependencyOptionsID,DependencyPercentage,	EmployerKey,AuditLogonID)
					Values	('+ltrim(@NewDePProductsID)+','+ltrim(@EmployersID)+','+isnull(str(ltrim(@PrimaryProductID)),@Str1)+',
					'+isnull(str(ltrim(@DependencyProductID)),@Str1)+','+isnull(str(ltrim(@PrimaryOptionsID)),@Str1)+','+isnull(str(ltrim(@DependencyOptionsID)),@Str1)+',
					'+isnull(str(ltrim(@DependencyPercentage)),0)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

					--print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				
					GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END			

RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewDepProductsID
	GOTO ReturnResult
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
