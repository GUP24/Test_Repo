SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_Carriers    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_Carriers]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_Carriers]
GO


/****** Object:  Stored Procedure dbo.stp_I_Carriers    Script Date: 05/01/2002 3:06:55 PM ******/

CREATE Procedure stp_I_Carriers
	@CarriersID int = NULL,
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
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @CarrierNameCount int

Declare @NewCarriersID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

Begin

	SET NOCOUNT ON

	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName Output

	If (@CampDBName != "")
		BEGIN
			
			Set @cmd1 = N''+' Select @CarrierNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Carriers Where Name = "'+ltrim(@Name)+'"'
			Set @paramdef = N' @CarrierNameCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CarrierNameCount Output
			
			If @CarrierNameCount > 0
				BEGIN
					Set @ReturnCode = 2
					Set @NewID = 0
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+'Select @NewCarriersID = isnull(max(CarriersID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.Carriers '
			Set @paramdef = N' @NewCarriersID int Output '
			Exec sp_executesql @cmd1, @paramdef, @NewCarriersID Output

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Carriers
			(CarriersID,Name,Address,Address2,City,State,Zip,Country,Phone,Fax,WebSite,ContactFirstName,
			ContactMiddleName,ContactLastName,ContactPhone,ContactEmail,EmployerKey,AuditLogonID)
			Values('+ltrim(@NewCarriersID)+',"'+ltrim(@Name)+'",'+isnull('"'+ltrim(@Address)+'"',@Str1)+',
			'+isnull('"'+ltrim(@Address2)+'"',@Str1)+','+isnull('"'+ltrim(@City)+'"',@Str1)+','+isnull('"'+ltrim(@State)+'"',@Str1)+',
			'+isnull('"'+ltrim(@Zip)+'"',@Str1)+','+isnull('"'+ltrim(@Country)+'"',@Str1)+','+isnull('"'+ltrim(@Phone)+'"',@Str1)+',
			'+isnull('"'+ltrim(@Fax)+'"',@Str1)+','+isnull('"'+ltrim(@WebSite)+'"',@Str1)+','+isnull('"'+ltrim(@ContactFirstName)+'"',@Str1)+',
			'+isnull('"'+ltrim(@ContactMiddleName)+'"',@Str1)+','+isnull('"'+ltrim(@ContactLastName)+'"',@Str1)+',
			'+isnull('"'+ltrim(@ContactPhone)+'"',@Str1)+','+isnull('"'+ltrim(@ContactEmail)+'"',@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			'+ltrim(@AuditLogonID)+' )'
			Exec (@cmd)
			If @@Error != 0 or @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode  = -1
			Set @NewID = 0
			GOTO ReturnResult
		END

RollbackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewCarriersID
	ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_Carriers to configuser
GO
 


