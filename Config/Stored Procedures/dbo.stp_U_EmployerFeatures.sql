SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployerFeatures    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployerFeatures]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployerFeatures]
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployerFeatures    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EmployerFeatures
	@EmpFeatureRecordID int = NULL,
	@EmployersID int = 0,
	@eeFeaturesID int,
	@GroupEmployerID int ,
	@EmployersFeaturesName varchar(100) = NULL,
	@EmployersFeaturesShortName varchar(100) = NULL,
	@FeaturesDisplayOrder int,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an existing feature.

	Modification Date	: 1/9/2003
	Modified By		: Yogesh 
	Description		: Removed FeaturesDescription field 

	Modification Date	: 11/30/2004
	Modified By		: scudd
	Description		: Modified for 6.0
**/

/** Test Variable Definition
Declare	@EmployersID int
Declare	@eeFeaturesID int
Declare	 @EmployersFeaturesName varchar(100)
Declare	@FeaturesDisplayOrder int
Declare	@FeaturesDescription varchar(1000)
Declare	@IsSelected int
Declare	@AuditLogonID int
Declare	@ReturnCode int 
Declare 	@CNFServerInfoID int
Declare @EmployerKey varchar(30)
Set @EmployersID = 2
Set @eeFeaturesID = 9
Set @IsSelected = 1
Set @AuditLogonID = 3333
Set @EmployersFeaturesName = "Testing-Complete"
Set @FeaturesDescription = "T"
Set @FeaturesDisplayOrder = 1
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @FeatureCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	Set @cmd1 = N''+' Select @EmpFeatureRecordID = EmpFeatureRecordID  from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@GroupEmployerID)+''
	Set @paramdef = N' @EmpFeatureRecordID  int Output'
	Exec sp_executesql @cmd1,@paramdef,@EmpFeatureRecordID Output

	If @CampDBName != "" and (@EmpFeatureRecordID is NOT NULL OR @EmpFeatureRecordID != 0)
		BEGIN
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersFeatures
			Set	FeaturesDisplayOrder = '+ltrim(@FeaturesDisplayOrder)+',
				EmployersFeaturesName = "' + ltrim(@EmployersFeaturesName) + '",
				EmployersShortFeatureName = ' + ltrim(@EmployersFeaturesShortName) + ',
				EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
				AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where	EmpFeatureRecordID = '+ltrim(@EmpFeatureRecordID)
--			print @cmd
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
END	
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_U_EmployerFeatures to configuser
GO
 

