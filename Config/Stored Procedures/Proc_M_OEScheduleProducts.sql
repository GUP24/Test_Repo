SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_OEScheduleProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_OEScheduleProducts]
GO

Create Procedure stp_M_OEScheduleProducts
	@OEScheduleProductsID int = NULL,
	@OESchedulesID int,
	@ProductsID int,
	@IsConfigured tinyint = 0,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@EmployersID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/9/2002
	Created By			: Yogesh P
	Description				: This procedure has been created to handle the additional functionality of OESchedules

	Modification Date	: 1/8/2003
	Modified By		: Yogesh 
	Description		: Added EmployersID as a part of Version 5.0
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @IsConfigured = 2
		BEGIN
			/**Set @cmd1 = N''+' Select @OEScheduleProductsID = isnull(max(OEScheduleProductsID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts '+''
			Set @paramdef = N' @OEScheduleProductsID int Output '
			Exec sp_executesql @cmd1,@paramdef,@OEScheduleProductsID Output**/
			
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts (OESchedulesID,ProductsID,EmployersID,AuditLogonID)
				Values('+ltrim(@OESchedulesID)+','+ltrim(@ProductsID)+','+ltrim(@EmployersID)+','+ltrim(@AuditLogonID)+')'
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If @cmd is null OR @cmd = ""
				GOTO RollbackTransaction

			GOTO CommitandComplete
		END
	Else If @IsConfigured = 4
		BEGIN
			Set @cmd1 = N''+' Select @OEScheduleProductsID = OEScheduleProductsID from '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts Where ProductsID = '+ltrim(@ProductsID)+' and
			OESchedulesID = '+ltrim(@OESchedulesID)+' and EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @OEScheduleProductsID int Output '
			Exec sp_executesql @cmd1,@paramdef,@OEScheduleProductsID Output

			If @OEScheduleProductsID is NOT NULL and @OEScheduleProductsID > 0
				BEGIN
					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts Where OEScheduleProductsID = '+ltrim(@OEScheduleProductsID)+''
					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If @cmd is null OR @cmd = ""
						GOTO RollbackTransaction

					GOTO CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = 2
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
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_OEScheduleProducts to configuser
GO
 

