SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_EventsProductsConfig    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EventsProductsConfig]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EventsProductsConfig]
GO
/****** Object:  Stored Procedure dbo.stp_U_EventsProductsConfig    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EventsProductsConfig
		@eeEventsID int,
		@EmployersID int,
		@ProductsID int,
		@ChangeAll  tinyint = 0,
		@FromOptOut tinyint = 0,
		@ToOptOut tinyint = 0,
		@IncreaseOption tinyint = 0,
		@DecreaseOption tinyint = 0,
		@IncreaseCoverage  tinyint = 0,
		@DecreaseCoverage tinyint = 0,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an exisitng record in the EventsProductsConfig table of Campus

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@eeEventsID int
DECLARE	@EmployersID int
DECLARE	@ProductsID int
DECLARE	@ChangeAll  tinyint
DECLARE	@FromOptOut tinyint
DECLARE	@ToOptOut tinyint 
DECLARE	@IncreaseOption tinyint 
DECLARE	@DecreaseOption tinyint
DECLARE	@IncreaseCoverage  tinyint 
DECLARE	@DecreaseCoverage tinyint
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int

Set @eeEventsID = 1
Set @EmployersID = 2
Set @ProductsID = 108
Set @ChangeAll = 0
Set @IncreaseOption = 0
Set @DecreaseOption = 0
Set @IncreaseCoverage = 0
Set @DecreaseCoverage = 0
Set @FromOptOut = 0
Set @ToOptOut = 0
Set @FromOptOut = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @RetVal int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag  = 0
				Set @TableName = 'EventsProductsConfig'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEventsProductsConfig'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	ChangeAll = '+isnull(ltrim(str(@ChangeAll)),0)+',FromOptOut = '+isnull(ltrim(str(@FromOptOut)),0)+',
			ToOptOut = '+isnull(ltrim(str(@ToOptOut)),0)+',IncreaseOption = '+isnull(ltrim(str(@IncreaseOption)),0)+',
			DecreaseOption = '+isnull(ltrim(str(@DecreaseOption)),0)+',IncreaseCoverage = '+isnull(ltrim(str(@IncreaseCoverage)),0)+',
			DecreaseCoverage = '+isnull(ltrim(str(@DecreaseCoverage)),0)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where	ProductsID = '+ltrim(@ProductsID)+' and EmployersID  ='+ltrim(@EmployersID)+' and eeEventsID = '+ltrim(@eeEventsID)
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

