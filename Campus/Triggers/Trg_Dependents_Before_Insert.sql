if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_Dependents_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Dependents_Before_Insert]
GO

CREATE TRIGGER dbo.Trg_Dependents_Before_Insert ON [dbo].[Dependents] 
INSTEAD OF INSERT
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		
CAMPUS VERSION: 6.6
DATE CREATED:	
AUTHOR: 	

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
___________________________________________________________________________________________________________________
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @PersonsID int, @IsBeneficiary int, @FirstName varchar(50), @LastName varchar(50), @eeDependentRelationID int

		select @PersonsID = PersonsID, @IsBeneficiary = IsBeneficiary, @FirstName = FirstName, @LastName = LastName, @eeDependentRelationID = eeDependentRelationID 
		from inserted

		If Not Exists(select * from Dependents Where PersonsID = @PersonsID and IsBeneficiary = @IsBeneficiary 
				and FirstName = @FirstName and LastName = @LastName and eeDependentRelationID = @eeDependentRelationID)
			Insert Into Dependents Select * from Inserted
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Insert Into Dependents
			(DependentsID,PersonsID,EmployersID,MapperID,DependentOrder,IsBeneficiary,FirstName,MiddleName,LastName,NameSuffix,eeGenderID,
			SSN,TaxID,DateOfBirth,eeMaritalStatusID,Title,Email,SameAddressAsPerson,Address,Address2,City,State,Zip,County,Country,HideUnhideFlag,
			HomePhone,WorkPhone,DeathDate,MedicareABeginDate,MedicareAEndDate,MedicareBBeginDate,MedicareBEndDate,MedicareNumber,MedicareReason,
			eeDependentRelationID,eeDependentStatusID,eeSalutationID,EmployerKey,DataChangeDate,AuditLogonID,VerificationFlag,VerificationChangeDate)
		Select DependentsID,PersonsID,EmployersID,MapperID,DependentOrder,IsBeneficiary,FirstName,MiddleName,LastName,NameSuffix,eeGenderID,
			SSN,TaxID,DateOfBirth,eeMaritalStatusID,Title,Email,SameAddressAsPerson,Address,Address2,City,State,Zip,County,Country,HideUnhideFlag,
			HomePhone,WorkPhone,DeathDate,MedicareABeginDate,MedicareAEndDate,MedicareBBeginDate,MedicareBEndDate,MedicareNumber,MedicareReason,
			eeDependentRelationID,eeDependentStatusID,eeSalutationID,EmployerKey,DataChangeDate,AuditLogonID,VerificationFlag,VerificationChangeDate
		From Inserted
	END

 GO
