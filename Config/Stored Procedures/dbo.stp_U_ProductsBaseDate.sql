SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_ProductsBaseDate    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_ProductsBaseDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_ProductsBaseDate]
GO


/****** Object:  Stored Procedure dbo.stp_U_ProductsBaseDate    Script Date: 05/01/2002 3:09:18 PM ******/

Create Procedure stp_U_ProductsBaseDate
		@ProductsID int,
		@EmployersID int,
		@BaseDateforCostAgeCalculationID int = 0,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the BaseDateforCostAgeCalculationID on the CY\NY Products

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @EmployersID int
Declare @BaseDateforCostAgeCalculationID int
Declare @AuditLogonID int
Declare @CNFServerInfoID int
Declare @NYFlag tinyint
Declare @ReturnCode int

Set @ProductsID = 119
Set @EmployersID = 2
Set @BaseDateforCostAgeCalculationID = 10
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 0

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
				Set @TableName = 'Products'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearProducts'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
					
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
				Set	BaseDateforCostAgeCalculationID = '+isnull(ltrim(str(@BaseDateforCostAgeCalculationID)),@Str1)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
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
Grant Execute on stp_U_ProductsBaseDate to configuser
GO
 
