
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_showPersonCOBStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_showPersonCOBStatus]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Stp_showPersonCOBStatus 
(
@PersonID int , @PersonCOBCoverageID int, @UserTypeFlag int, @TableFlag int
)
WITH ENCRYPTION
AS

/********************************************************************************
FOR:		show PersonCOBStatus
CAMPUS VERSION: 4.5
DATE CREATED:	07/07/02
AUTHOR: 	Subhash

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
8/14/2002	Subhash		eeDynamicColumnsID was modified for ListID
********************************************************************************/

--select * from PersonCOBCoverage where 0 = 1
set nocount on

Declare @EmployersID int, @PHLastName varchar(50), @PHFirstName varchar(50), @PHMiddleName  varchar(50), @PHSSN char(11), @OICompanyName varchar(50),
	@OIInsuranceType varchar(50), @OIPlanName varchar(50), @OIPolicyNumber varchar(50), @OIRefQualifierID varchar(30), @OICoverageLevel varchar(50), 
	@OIEffectiveDate smalldatetime, @OITerminationDate smalldatetime, @OtherEmpProdInsurance varchar(50), @ResponsiblePayerSequence varchar(50), 
	@EmployerKey varchar(30), @AuditLogonID int

Declare @Caption varchar(1000), @TableName varchar(50), @Name varchar(50), @NameProperty varchar(50), @IDProperty  varchar(50), @ColumnOrder int, 
	@OrgFieldValue varchar(50), @value varchar(200), @CheckValue varchar(100), @ListTableName Varchar(100), @eeFieldTypeID int, @NeedEmployerID int,
	@MaximumLength int, @HaveList int, @Required int, @EditFlag int, @ForViewableFlag int, @ForUpdateableFlag int, @ForInsertableFlag int, 
	@ValidatedByASP int

Select @EmployersID = EmployersID, @PHLastName = PHLastName, @PHFirstName = PHFirstName, @PHMiddleName  = PHMiddleName, @PHSSN = PHSSN, 
	@OICompanyName = OICompanyName, @OIInsuranceType = OIInsuranceType, @OIPlanName = OIPlanName, @OIPolicyNumber = OIPolicyNumber, 
	@OIRefQualifierID = OIRefQualifierID, @OICoverageLevel = OICoverageLevel, @OIEffectiveDate = OIEffectiveDate, @OITerminationDate = OITerminationDate, 
	@OtherEmpProdInsurance = OtherEmpProdInsurance, @ResponsiblePayerSequence = ResponsiblePayerSequence, @EmployerKey = EmployerKey, @AuditLogonID = AuditLogonID 
	from PersonCOBCoverage where PersonCOBCoverageID = @PersonCOBCoverageID

Create table #tmp1 (CaptionName Varchar(100), CaptionValue varchar(200), IDPropertyName Varchar(100), NamePropertyName Varchar(100), ListTableName Varchar(100), 
			FieldType Int, RequiredFlag Int, EditFlag Int, InsertFlag int, ListFlag Int, EmployersID int, MaximumLength int)

Declare DYCols cursor for
	
	-- Made the select query for the PersonFlag
	SELECT DC.Caption, DC.ColumnOrder, DC.ForViewableFlag, DC.ForUpdateableFlag, DC.ForInsertableFlag, DC.UserTypeFlag, DC.ValidatedByASP, 
		eeDC.ListTableName, eeDC.eeFieldTypeID, eeDC.NeedEmployerID, eeDC.NameProperty, eeDC.IDProperty, eeDC.MaximumLength, eeDC.HaveList, eeDC.RequiredFlag
		FROM DynamicColumns DC INNER JOIN eeDynamicColumns eeDC ON DC.eeDynamicColumnsID = eeDC.eeDynamicColumnsID
		WHERE DC.EmployersID = @EmployersID and DC.UserTypeFlag = @UserTypeFlag and eeDC.eeDynamicTablesID = @TableFlag
		ORDER By DC.ColumnOrder
open DYCols

Fetch next from  DYCols into @Caption, @ColumnOrder, @ForViewableFlag, @ForUpdateableFlag, @ForInsertableFlag, @UserTypeFlag, @ValidatedByASP,
		@ListTableName, @eeFieldTypeID, @NeedEmployerID, @NameProperty, @IDProperty, @MaximumLength, @HaveList, @Required

While (@@fetch_status = 0)
Begin
	if @ForViewableFlag = 1
	Begin
		Set @Value = ""
		if @NameProperty is null
			set @CheckValue = @IDProperty
		else
			set @CheckValue = @NameProperty
		
		if ltrim (@CheckValue) = 'OIInsuranceTypeName'  
		Begin
			Select 	@Value	 = ListValue from eeDynamicTableListValue where ListID = @OIInsuranceType and eeDynamicColumnsID = 112
		End
		else if ltrim (@CheckValue) = 'ResponsiblePayerSequenceName'  
		Begin
			Select 	@Value	 = ListValue from eeDynamicTableListValue where ListID = @ResponsiblePayerSequence and eeDynamicColumnsID = 120
		End
		else
		Begin
			Select @Value =  Case  @CheckValue
				When 'PHLastName' then  @PHLastName  When 'PHFirstName' then @PHFirstName  When 'PHMiddleName' then @PHMiddleName 
				When 'PHSSN' then @PHSSN  When 'OICompanyName' then @OICompanyName  When 'OIPlanName' then @OIPlanName
				When 'OIPolicyNumber' then @OIPolicyNumber  When 'OIRefQualifierID' then @OIRefQualifierID  
				When 'OICoverageLevel' then @OICoverageLevel  When 'OIEffectiveDate' then Cast(@OIEffectiveDate as varchar(50))  
				When 'OITerminationDate' then Cast(@OITerminationDate as varchar(50))  When 'OtherEmpProdInsurance' then @OtherEmpProdInsurance 
				When 'EmployerKey' then @EmployerKey  When 'AuditLogonID' then Cast(@AuditLogonID as varchar(50))
				end
		End
		Insert into #tmp1 (CaptionName , CaptionValue , IDPropertyName , NamePropertyName , ListTableName , FieldType , RequiredFlag , EditFlag, InsertFlag, ListFlag, EmployersID, MaximumLength )
				values (@Caption, @Value, @IDProperty, @NameProperty, @ListTableName, @eeFieldTypeID, @Required, @ForUpdateableFlag, @ForInsertableFlag, @HaveList, @EmployersID, @MaximumLength)
	end
	Fetch next from  DYCols into @Caption, @ColumnOrder, @ForViewableFlag, @ForUpdateableFlag, @ForInsertableFlag, @UserTypeFlag, @ValidatedByASP,
		@ListTableName, @eeFieldTypeID, @NeedEmployerID, @NameProperty, @IDProperty, @MaximumLength, @HaveList, @Required
End

Select * from #tmp1

Deallocate DYCols


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_showPersonCOBStatus]  TO [eeCampus]
GO




