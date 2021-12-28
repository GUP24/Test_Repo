
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_Change]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
Drop procedure [dbo].[Stp_Change]
GO
/********************************************************************************
FOR:		Cost Processing
CAMPUS VERSION:	4.5
DATE CREATED:	08/19/2002
AUTHOR: 	Subhash
DESCRIPTION:	Will Populate cost processing table based on any change of Person information
		required for automated cost calculation Schedule Job.	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
10/18/2004		yogesh		changed the logic to enter a row for any salary based changes that may be done on CY.
							in case a salary changes comes and the associated costfield is not configured this
							procedure will insert a new record in this table with Status as 5		
4/15/2005		yogesh		changed float to decimal(18,4)							
_________________________________________________________________________________

********************************************************************************/
Create Procedure [dbo].[Stp_Change]
	@PersonsID int, 
	@EmployersID int,
	@eeCostFieldID int,
	@OldValue varchar(25),
	@NewValue varchar(25) 

AS

Declare @CPRecordID int, @eeFieldTypeID int, @Cnt int

BEGIN
	SET NOCOUNT ON

	Select @Cnt = count(*) from EmployersCostFieldConfig where Employersid = @EmployersID 
		and eeCostFieldID = @eeCostFieldID and (CalculateCostFlag > 0 or CalculateVolumeFlag > 0)

	set @OldValue = ltrim(rtrim(@OldValue))
	if @OldValue = ''
		set @OldValue = Null
	set @NewValue = ltrim(rtrim(@NewValue))
	if @NewValue = ''
		set @NewValue = Null
	-- convert into proper data type for comparision (ex: like date fields 3/4/2002 and 03/4/02)
	
	if(@OldValue is not null and @NewValue is not null)
		begin
		select @eeFieldTypeID = eeFieldTypeID from eeCostField where eeCostFieldID = @eeCostFieldID
		if(@eeFieldTypeID = 2) -- date
			select @OldValue = cast(@OldValue as smalldatetime), @NewValue = cast(@NewValue as smalldatetime)
		else if (@eeFieldTypeID = 9) -- currency
			select @OldValue = cast(@OldValue as decimal(18,4)), @NewValue = cast(@NewValue as decimal(18,4))
		else if (@eeFieldTypeID = 10) -- integer
			select @OldValue = cast(@OldValue as integer), @NewValue = cast(@NewValue as integer)
		end
		
	-- if the old value and new value are different, log into CostProcessing Table.	
	if ((@OldValue <> @NewValue) or (@OldValue is null and @NewValue is not null) or (@OldValue is not null and @NewValue is null))
		begin
			select @CPRecordID = isnull(Max(CostProcessingRecordID),0) + 1 from CostProcessing
			Insert into CostProcessing (CostProcessingRecordID, PersonsID, EmployersID, eeCostFieldID, StatusFlag, AuditLogonID,OldValue,NewValue )
				Values (@CPRecordID, @PersonsID, @EmployersID, @eeCostFieldID,Case When (@Cnt > 0) then 0 Else 5 End,-5,@OldValue,@NewValue)
		end

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
