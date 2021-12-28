if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_DepCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_DepCov_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_DepCov_InsertUpdate ON dbo.DependentCoverage 
FOR INSERT, UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 10.02
DATE CREATED:	[01/11/2010]
AUTHOR: 	Subhash
DESC:	Dep Cov was Termed earlier by an event such as EE Term or Life Event, 
		then adjust the term date on the prior termed coverages those are pending/future approved (QC# 9948)

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		if update(CoverageEndDate)
			begin 
				Declare @DCID int, @CED smalldatetime, @AuditLogonID int
				declare cDCInserted cursor FAST_FORWARD for 
					select 	dc.DependentCoveragesID, dc.CoverageEndDate, dc.AuditLogonID
					from 	DependentCoverage dc 
						INNER JOIN Inserted I on dc.DependentCoveragesID = I.DependentCoveragesID

				open cDCInserted
				fetch next from cDCInserted into 	@DCID, @CED, @AuditLogonID

				while @@fetch_status = 0
				begin
					if (@CED is not null and Exists(select * from AppDependentCoverage 
													where DependentCoveragesID = @DCID and CoverageEndDate > @CED))
					begin
						update AppDependentCoverage
						set CoverageEndDate = @CED,
							AuditLogonID = @AuditLogonID
						where DependentCoveragesID = @DCID 
								and CoverageEndDate > @CED 
					end
					
					fetch next from cDCInserted into 	@DCID, @CED, @AuditLogonID
				end
				close cDCInserted
				deallocate cDCInserted
			end
	END
GO