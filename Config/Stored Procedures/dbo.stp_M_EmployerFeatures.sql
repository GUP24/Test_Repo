SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_M_EmployerFeatures    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployerFeatures]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployerFeatures]
GO
/****** Object:  Stored Procedure dbo.stp_M_EmployerFeatures    Script Date: 05/01/2002 3:10:10 PM ******/
Create Procedure dbo.stp_M_EmployerFeatures
	@EmployersID int = 0,
	@eeFeaturesID int,
	@EmployersFeaturesName varchar(100),
	@EmployersFeaturesShortName varchar(100),
	@FeaturesDisplayOrder int,
	@AuditLogonID int,
	@IsConfigured int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@EmpFeatureRecordID int = NULL,
	@GroupEmployerID int,
	@OverrideFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure decides whether to implement a Insert/Update/Delete a feature for an employer.

	Modification Date	: 1/9/2003
	Modified By		: Yogesh 
	Description		: Removed the FeaturesDescription field

	Modification Date	: 11/30/2004
	Modified By		: scudd
	Description		: Modified for 6.0
	
	Modification Date	: 11/15/2004
	Modified By		: yogesh
	Description		: added code to return value if no processing is done.
	
	

**/
/** Test
DECLARE 	@EmpFeatureRecordID int
DECLARE	@EmployersID int
DECLARE	@eeFeaturesID int
DECLARE	@GroupEmployerID int 
DECLARE	@EmployersFeaturesName varchar(100)
DECLARE	@FeaturesDisplayOrder int
DECLARE	@FeaturesDescription varchar(1000) 
DECLARE	@AuditLogonID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 
Declare 	@OverrideFlag tinyint
DECLARE	@NewID int 
DECLARE 	@IsConfigured tinyint

Set @EmployersID = 25
Set @eeFeaturesID = 22
Select @GroupEmployerID = 17
Set @AuditLogonID = 3
--Set @EmployersFeaturesName = "Testing"
--Set @FeaturesDescription = "T"
Set @FeaturesDisplayOrder = 1
Set @CNFServerInfoID = 1
Test**/

Declare @CampDBName varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @FeatureBelongToID int
Declare @PreEmployersID int
Declare @CategoryID int
Declare @ExistingFeatures int
BEGIN

	If (@EmployersFeaturesShortName is Null or @EmployersFeaturesShortName = '')
		set @EmployersFeaturesShortName = 'Null'
	else
		set @EmployersFeaturesShortName = '"' + @EmployersFeaturesShortName + '"'

	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output 
	Set @cmd1 = N''+' Select @FeatureBelongToID = FeatureBelongToID,@CategoryID = CategoryID  from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+''
	Set @paramdef = N' @FeatureBelongToID int Output, @CategoryID int Output '
	Exec sp_executesql @cmd1, @paramdef, @FeatureBelongToID Output, @CategoryID Output
	
	Set @cmd1 = N''+' Select @GroupEmployerID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID = '+ltrim(@EmployersID)+''
	Set @paramdef = N' @GroupEmployerID int Output '
	Exec sp_executesql @cmd1, @paramdef, @GroupEmployerID Output
	
	Set @PreEmployersID = @EmployersID

	If @FeatureBelongToID = 0 and @CategoryID in (3,6)
		Set @EmployersID = 0

--	Select @GroupEmployerID
	--Select @EmployersID

	Set @cmd1 = N''+' select @ExistingFeatures = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and EmployersID = '+ltrim(@EmployersID)+'
						and GroupEmployerID = '+ltrim(@GroupEmployerID)
	Set @paramdef = N' @ExistingFeatures int Output '
	Exec sp_executesql @cmd1, @paramdef, @ExistingFeatures Output

	If (@EmployersFeaturesName <> '' or @EmployersFeaturesName is not Null) and @ExistingFeatures = 0
		Begin
			Exec stp_I_EmployerFeatures @EmpFeatureRecordID, @EmployersID, @eeFeaturesID, @GroupEmployerID, @EmployersFeaturesName, @EmployersFeaturesShortName, @FeaturesDisplayOrder, @AuditLogonID, @EmployerKey, @CNFServerInfoID, @ReturnCode Output, @NewID Output	
		End
	Else If (@EmployersFeaturesName <> '' or @EmployersFeaturesName is not Null) and @ExistingFeatures > 0
		Begin
			Exec stp_U_EmployerFeatures @EmpFeatureRecordID, @EmployersID, @eeFeaturesID, @GroupEmployerID, @EmployersFeaturesName, @EmployersFeaturesShortName, @FeaturesDisplayOrder, @AuditLogonID, @EmployerKey, @CNFServerInfoID, @ReturnCode Output
			Set @NewID = 0
		End
	Else If (@EmployersFeaturesName = '' or @EmployersFeaturesName is Null) and @ExistingFeatures > 0
		Begin
			Exec stp_D_EmployerFeatures @EmployersID, @eeFeaturesID, @GroupEmployerID, @OverrideFlag, @CNFServerInfoID, @PreEmployersID, @ReturnCode Output, @NewID Output
		End
	Else
		Begin
			Set @ReturnCode = 0
			Set @NewID = 0
		End
/*
	If @IsConfigured = 2
		Exec stp_I_EmployerFeatures @EmpFeatureRecordID,@EmployersID,@eeFeaturesID,@GroupEmployerID,@EmployersFeaturesName,
			@FeaturesDisplayOrder,@AuditLogonID,@EmployerKey,@CNFServerInfoID,@ReturnCode Output,@NewID Output
	Else If @IsConfigured = 3
		BEGIN
			Exec stp_U_EmployerFeatures @EmpFeatureRecordID,@EmployersID,@eeFeaturesID,@GroupEmployerID,@EmployersFeaturesName,
				@FeaturesDisplayOrder,@AuditLogonID,@EmployerKey,@CNFServerInfoID,@ReturnCode Output
			Set @NewID = 0
		END
	Else If @IsConfigured = 4
			Exec stp_D_EmployerFeatures @EmployersID,@eeFeaturesID,@GroupEmployerID,@OverrideFlag,@CNFServerInfoID,@PreEmployersID,@ReturnCode Output,@NewID Output
*/
--Select @ReturnCode
--Select @NewID
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
