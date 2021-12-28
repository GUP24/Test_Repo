if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DataExtractDescription]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataExtractDescription]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stp_I_DataExtractDescription
	@DataExtractsID int = NULL,
	@EmployersID int = 0,
	@DataExtractName varchar(100),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@DataExtractDescription varchar(1000),
	@StoredProcedure varchar(50),
	@ReturnCode int Output,
	@NewID int Output

as

--Test Data Section
--Declare @DataExtractsID int,@EmployersID int,@DataExtractName varchar(100),@AuditLogonID int,@CNFServerInfoID int,
--	@DataExtractDescription varchar(1000),@StoredProcedure varchar(50),@ReturnCode int,@NewID int 
--Select @DataExtractsID=1,@EmployersID=26,@DataExtractName='PR Test',@AuditLogonID=-2,@CNFServerInfoID=1,
--	@DataExtractDescription='Test Desc - entered through Query Analyzer' 
--End Test Data Section

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/20/2004
	Created By		: Carlis Knight
	Description		: This Procedure Inserts data in the DataExtractDescription table 
	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @NewDEID int
Declare @cmd1 nvarchar(2000)
Declare @paramdef nvarchar(100)
Declare @LocParameterID int

CREATE TABLE #tblSingleLocation(
	intDEID int)

Set @ReturnCode = 1
Set @NewID = 0
Set @cmd = ''

BEGIN
	SET NOCOUNT ON
	Set XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
 	    If @EmployersID != -1
		BEGIN
			Set @cmd = 'Insert into #tblSingleLocation 
				SELECT DataExtractsID 
				FROM '+ltrim(@CampDBName)+'.dbo.DataExtracts
				WHERE StoredProcedure IN ("DE_PremiumProcessingContributionsByLocation","DE_PremiumProcessingEnrollmentsByLocation")'

			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql @cmd1


			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.DataExtractDescription
					(DataExtractsID,employersID,DataExtractName,description,AuditLogonID)
				Values('+ltrim(@DataExtractsID)+','+ltrim(@employersID)+',"'+ltrim(@DataExtractName)+'",
					"'+ltrim(@DataExtractDescription)+'",'+ltrim(@AuditLogonID)+' )'

			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql @cmd1

			If @@Error != 0  OR @@RowCount <= 0 OR @cmd = ""
				Set @ReturnCode = 1
			Else
				BEGIN
					Set @ReturnCode = 0

					-- Add a default of 0 for location parameters
					Set @cmd = '	Select @LocParameterID=dataExtractParameterID 
							From '+ltrim(@CampDBName)+'.dbo.dataExtractParameters
							Where dataExtractsID = '+ltrim(@DataExtractsID)+' and eeParametersID=9
								AND dataExtractsID NOT IN (SELECT intDEID FROM #tblSingleLocation)'
					Set @paramdef = N' @LocParameterID int OUTPUT'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Exec sp_executesql @cmd1,@paramdef,@LocParameterID Output
					
					If @LocParameterID IS NOT NULL
						EXEC stp_I_DataExtractParameterDefaultValues
							@LocParameterID,
							@EmployersID,
							0,
							@AuditLogonID,
							@CNFServerInfoID,
							@ReturnCode output
				END
		END
	    Else 
		BEGIN
			Set @cmd = 'Select @NewDEID = IsNull(max(DataExtractsID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.DataExtracts'
			Set @paramdef = N' @NewDEID int OUTPUT'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql @cmd1,@paramdef,@NewDEID Output

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.DataExtracts
					(DataExtractsID,storedProcedure,defaultDataExtractName,defaultDescription,AuditLogonID)
				Values('+ltrim(@NewDEID)+',"'+ltrim(@StoredProcedure)+'","'+ltrim(@DataExtractName)+'",
					"'+ltrim(@DataExtractDescription)+'",'+ltrim(@AuditLogonID)+' )'

			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql @cmd1

			If @@Error != 0  OR @@RowCount <= 0 OR @cmd = ""
				Set @ReturnCode = 1
			Else
				Set @ReturnCode = 0
				Set @NewID = @NewDEID
		END
	Else
		Set @ReturnCode = -1
END	


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


