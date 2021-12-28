SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_Carriers    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_Carriers]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_Carriers]
GO


/****** Object:  Stored Procedure dbo.stp_U_Carriers    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_Carriers
	@CarriersID int ,
	@Name varchar(50),
	@Address varchar(50) = NULL,
	@Address2  varchar(50) = NULL,
	@City varchar(30) = NULL,
	@State char(2) = NULL,
	@Zip char(10) =NULL,
	@Country varchar(30) = NULL,
	@Phone char(20) = NULL,
	@Fax varchar(25) = NULL,
	@WebSite varchar(25) = NULL,
	@ContactFirstName varchar(50) = NULL,
	@ContactMiddleName varchar(15) = NULL,
	@ContactLastName varchar(50) = NULL,
	@ContactPhone char(20) = NULL,
	@ContactEmail varchar(40) = NULL,
	@CNFServerInfoID int,
	@EmployerKey varchar(30) = Null,	
	@AuditLogonID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as

/**
	Creation Date : 2/27/2002
	Created By : Yogesh P
	Description: This Stored Procedure updates an existing Carrier information.
**/
/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @CarrierNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1

Begin
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName Output
	
	Set @cmd1 = N''+' Select @CarrierNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Carriers Where CarriersID != '+ltrim(@CarriersID)+' and Name = "'+ltrim(@Name)+'"'
	Set @paramdef = N' @CarrierNameCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@CarrierNameCount Output

	If (@CampDBName != "")
		BEGIN
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Carriers
			Set	Name = "'+ltrim(@Name)+'",	Address  = '+isnull('"'+ltrim(@Address)+'"',@Str1)+',	Address2 = '+isnull('"'+ltrim(@Address2)+'"',@Str1)+',
			City = '+isnull('"'+ltrim(@City)+'"',@Str1)+',	State = '+isnull('"'+ltrim(@State)+'"',@Str1)+',Zip = '+isnull('"'+ltrim(@Zip)+'"',@Str1)+',
			Country = '+isnull('"'+ltrim(@Country)+'"',@Str1)+',Phone = '+isnull('"'+ltrim(@Phone)+'"',@Str1)+',Fax = '+isnull('"'+ltrim(@Fax)+'"',@Str1)+',
			WebSite = '+isnull('"'+ltrim(@WebSite)+'"',@Str1)+',ContactFirstName = '+isnull('"'+ltrim(@ContactFirstName)+'"',@Str1)+',
			ContactMiddleName = '+isnull('"'+ltrim(@ContactMiddleName)+'"',@Str1)+',ContactLastName = '+isnull('"'+ltrim(@ContactLastName)+'"',@Str1)+',
			ContactPhone = '+isnull('"'+ltrim(@ContactPhone)+'"',@Str1)+',ContactEmail = '+isnull('"'+ltrim(@ContactEmail)+'"',@Str1)+',
			EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+' Where CarriersID = '+ltrim(@CarriersID)
			Exec (@cmd)
			If @@Error != 0  or @@RowCount <= 0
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
	GOTO ReturnResult
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_Carriers to configuser
GO
 


