if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_NYPersCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_NYPersCov_InsertUpdate]
GO


SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYPersCov_InsertUpdate ON dbo.NextYearPersonCoverage 
FOR INSERT, UPDATE 
AS


/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		NextYearPersonCoverage Record Insert & Update
CAMPUS VERSION: 10.02
DATE CREATED:	[1/29/2010}
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
1/29/2010	Subhash		QC#10526: Reset persons HSA contribution		
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsID int, @EmployersID int, @ProductsID int, @OptionsID int, @CED smalldatetime, @eeEventID int, @EventDate smalldatetime, @AuditLogonID int
Declare @CED_deleted smalldatetime, @PCID int, @eeProductTypeID int, @optoutflag tinyint, @CCD smalldatetime

select @PersonsID = I.PersonsID, @EmployersID = I.EmployersID, @ProductsID = I.ProductsID, @OptionsID = I.OptionsID, @CED = I.CoverageEndDate, 
		@eeEventID = I.eeEventID, @EventDate = I.EventDate, @AuditLogonID = I.AuditLogonID, @PCID = I.PersonsCoverageID, @eeProductTypeID = pr.eeProductTypeID,
		@optoutflag = o.optoutflag, @CCD = I.CoverageChangeDate
From NextYearPersonCoverage pc, Inserted I, products pr, options o
Where pc.PersonsCoverageID = I.PersonsCoverageID
	and pr.productsid = I.productsid
	and o.optionsid = I.optionsid

select @CED_deleted = CoverageEndDate from Deleted

--select '@CED', @CED, '@CED_deleted', @CED_deleted, '@PCID', @PCID, '@eeProductTypeID', @eeProductTypeID, '@optoutflag', @optoutflag

-- reset persons HSA contribution QC# 10526
If ((@CED is not null) AND (@CED != isnull(@CED_deleted,'')) AND @eeProductTypeID = 14 and @optoutflag = 0)
	BEGIN
		if datediff(day, @CCD, @CED) = 0 -- coverage not effective 
			set @CED = dateadd(day, -1, @CED) 

		Exec stp_P_ResetPersonsHSAContribution @PersonsID, @EmployersID, @ProductsID, @CED, 1, 0, @AuditLogonID
	END

END

GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

