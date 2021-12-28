CREATE Procedure stp_S_StateEligibilityList
	@EligibilityType tinyint,
	@EmployersID int,
	@HomeWorkFlag tinyint = Null,
	@OptionsID int = Null,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/4/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the data for the StateEligibility

	Modification Date	: 1/2/2003
	Modified By		: Yogesh P
	Description		: This list was returning data incorrectly for State = XX. .It was reporting as not cnfigured even if the State was configured
**/

/** Test Variable Definition
DECLARE	@EligibilityType tinyint
DECLARE	@EmployersID int
DECLARE	@HomeWorkFlag tinyint 
DECLARE	@OptionsID int 
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint

Set @EligibilityType = 3
Set @EmployersID= 2
Set @HomeWorkFlag = 1
Set @OptionsID  = 259
Set @CNFServerInfoID = 1
Set @NYFlag = 0
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @TableName varchar(50)
Declare @OptionsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			If @EligibilityType = 2
				Set @TableName = 'EmployersStateOptions'
		
			Set @OptionsTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
				If @EligibilityType = 2
				Set @TableName = 'NextYearEmpStateOpts'
		
			Set @OptionsTableName = 'NextYearOptions'
		END
	Else
		BEGIN
			If @EligibilityType = 2
				Set @TableName = 'EmployersStateOptions'
		
			Set @OptionsTableName = 'Options'
		END

	If @OptionsID is Null
		Begin
			Set @cmd = 'Select ees.eeStatesID, ees.State,IsSelected = 0,EmployerKey = Null,StateEligibilityID = Null,HomeWorkFlag = 0,NYFlag = 0
					from '+ltrim(@CampDBName)+'.dbo.eeStates ees '
		End
	Else 
		BEGIN
			 if @EligibilityType = 2
				Set @cmd =	'Select ees.eeStatesID,ees.State,eso.EmployerKey,eso.EmployersStatesOptionsID as StateEligibilityID,eso.HomeWorkFlag,
 							Case IsNull(eso.eeStatesID,-1) When -1 Then 0 Else 1 End as IsSelected,
						(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearEmpStateOpts Where eeStatesID = ees.eeStatesID and 
						EmployersStatesOptionsID = eso.EmployersStatesOptionsID and HomeWorkFlag = eso.HomeWorkFlag) as NYFlag
						from '+ltrim(@CampDBName)+'.dbo.eeStates ees LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' eso ON
						ees.eeStatesID = eso.eeStatesID and eso.OptionsID = '+ltrim(@OptionsID)+' and eso.EmployersID = '+ltrim(@EmployersID)+' and 
						eso.HomeWorkFlag = '+ltrim(@HomeWorkFlag)
		END
		Set @cmd = @cmd + ' Order By ees.State '
--	print @cmd
	Exec (@cmd)
END